# frozen_string_literal: true

# Turns a checked scan into orders, once. Everything happens in one transaction: either
# the whole plan the operator saw is saved, or nothing is.
#
#   Oroshi::OrderSheets::Confirm.call(scan, user: current_user, digest: params[:digest], choices: {})
class Oroshi::OrderSheets::Confirm
  class Error < StandardError; end
  class AlreadyConfirmed < Error; end
  # The orders or rows are no longer what the operator was shown.
  class PlanChanged < Error; end
  class NotReady < Error; end

  # An order the models refuse; the message names the row.
  class InvalidOrder < Error
    def initialize(line, record)
      super("#{line.buyer.handle} / #{line.product_variation.handle}: #{record.errors.full_messages.to_sentence}")
    end
  end

  def self.call(...) = new(...).call

  def initialize(scan, user:, digest:, choices: {})
    @scan = scan
    @user = user
    @digest = digest
    @choices = choices
  end

  def call
    Oroshi::OrderSheetScan.transaction do
      claim
      @scan.reload
      lock_orders
      plan = Oroshi::OrderSheets::Plan.new(@scan, choices: @choices)
      raise PlanChanged unless plan.digest == @digest
      raise NotReady if plan.blockers?

      @scan.update!(confirm_snapshot: save(plan))
    end
    learn
    @scan
  rescue Error
    @scan.reload
    raise
  end

  private

  # The orders are saved by now; a problem here must not look like a failed confirm.
  def learn
    Oroshi::OrderSheetLearnJob.perform_later
  rescue StandardError => error
    Rails.logger.error("[order_sheets] learning not started: #{error.class}")
  end

  # One request wins, on SQLite too (where row locks do nothing).
  def claim
    won = Oroshi::OrderSheetScan.kept.where(id: @scan.id, status: "ready_for_review").update_all(
      status: "confirmed", confirmed_at: Time.current, confirmed_by_id: @user.id, updated_at: Time.current
    )
    return if won == 1

    raise @scan.reload.confirmed? ? AlreadyConfirmed : NotReady
  end

  # Holds the buyers and their orders of the day, so that another sheet or an open order
  # form cannot add, ship or bill one between the plan and the save.
  def lock_orders
    buyer_ids = @scan.items.map(&:buyer_id).compact.uniq
    Oroshi::Buyer.where(id: buyer_ids).order(:id).lock.load
    Oroshi::Order.where(buyer_id: buyer_ids, shipping_date: @scan.shipping_date).order(:id).lock.load
  end

  # Bundled orders last: they need the id of the order they join.
  def save(plan)
    alone, bundled = plan.lines.select(&:target).partition { |line| line.bundle_with.nil? }
    (alone + bundled).map { |line| save_line(line) }
  end

  def save_line(line)
    order = line.target
    before = line.before if line.replaces?
    line.replaces? ? replace(order, before, line.quantities) : create(order, line)
    Oroshi::OrderSheetScanItem.where(id: line.items.map(&:id)).update_all(order_id: order.id, updated_at: Time.current)
    { "order_id" => order.id, "action" => line.action, "item_ids" => line.items.map(&:id),
      "before" => before, "after" => line.quantities }
  rescue ActiveRecord::RecordInvalid => error
    raise InvalidOrder.new(line, error.record)
  end

  def replace(order, before, after)
    order.update!(after) unless before == after
  end

  def create(order, line)
    joined = line.bundle_with
    order.bundled_with_order_id = (joined.is_a?(Oroshi::Order) ? joined : joined.target).id if joined
    order.save!
    order.order_categories = line.fill.order_categories # needs the id
  end
end
