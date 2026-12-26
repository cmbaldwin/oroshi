# frozen_string_literal: true

require "test_helper"
require_relative "../../../support/order_sheet_world"

# Money tests: what confirming writes, and that it writes all of it once or nothing.
class Oroshi::OrderSheets::ConfirmTest < ActiveSupport::TestCase
  include OrderSheetWorld

  Confirm = Oroshi::OrderSheets::Confirm

  setup do
    build_order_sheet_world
    @user = create(:user, :admin)
  end

  def confirm(choices = {}, digest: plan(choices).digest, scan: Oroshi::OrderSheetScan.find(self.scan.id))
    Confirm.call(scan, user: @user, digest: digest, choices: choices)
  end

  def figures(order) = order.reload.attributes.slice(*Oroshi::OrderSheets::Plan::QUANTITIES).values

  def assert_nothing_saved(error)
    given = scan.reload.attributes
    raised = nil
    assert_no_difference -> { Oroshi::Order.count } do
      raised = assert_raises(error) { yield }
    end
    assert_equal given, scan.reload.attributes
    assert_empty scan.items.where.not(order_id: nil)
    raised
  end

  test "creates the planned order with its costs and links the rows" do
    past_order(add_buyer_optional_cost: true)
    items = [ row(3), row(2, cell: "3:1") ]
    result = nil
    assert_difference -> { Oroshi::Order.count }, 1 do
      result = confirm
    end
    order = Oroshi::Order.order(:id).last
    assert_equal [ 50, 5, 2 ], figures(order)
    assert_equal [ "confirmed", date, date + 2, date - 1, date + 19, 120.0, 0.0, nil ],
                 [ order.status, order.shipping_date, order.arrival_date, order.manufacture_date, order.expiration_date,
                   order.sale_price_per_item, order.adjustment, order.note ]
    assert_equal 5 * (5 + 7 + 100) + 2 * 300, order.shipping_cost
    assert_equal [ order.id ], items.map { |item| item.reload.order_id }.uniq
    assert result.confirmed?
    assert_equal @user, result.confirmed_by
    assert_in_delta Time.current, result.confirmed_at, 10
    assert_equal [ { "order_id" => order.id, "action" => "create", "item_ids" => items.map(&:id), "before" => nil,
                     "after" => { "item_quantity" => 50, "receptacle_quantity" => 5, "freight_quantity" => 2 } } ],
                 scan.reload.confirm_snapshot
  end

  test "copies the categories of the template and leaves the template alone" do
    source = template
    category = Oroshi::OrderCategory.create!(name: "定期", color: "#123456")
    source.order_categories = [ category ]
    row
    confirm
    order = Oroshi::Order.non_template.sole
    assert_equal [ category ], order.order_categories.to_a
    assert_equal [ source ], Oroshi::OrderTemplate.all.map(&:order)
    assert_equal [ "前回のメモ", 9.0 ], [ source.reload.note, source.adjustment ]
  end

  test "replacing changes the three quantities only" do
    existing = past_order(shipping_date: date, status: :estimate)
    category = Oroshi::OrderCategory.create!(name: "定期", color: "#123456")
    existing.order_categories = [ category ]
    row(6, order_overrides: { "sale_price_per_item" => "999" })
    before = existing.reload.attributes
    assert_no_difference(-> { Oroshi::Order.count }) { confirm }
    changed = existing.reload.attributes.reject { |name, value| before[name] == value }.keys
    assert_equal %w[freight_quantity item_quantity materials_cost receptacle_quantity shipping_cost updated_at], changed.sort
    assert_equal [ 60, 6, 2 ], figures(existing)
    assert_equal 6 * 105 + 2 * 300, existing.shipping_cost
    assert_equal [ category ], existing.order_categories.to_a
    entry = scan.reload.confirm_snapshot.sole
    assert_equal [ "replace", existing.id, 20, 60 ],
                 [ entry["action"], entry["order_id"], entry["before"]["item_quantity"], entry["after"]["item_quantity"] ]
  end

  test "add makes a separate order, skip makes none" do
    existing = past_order(shipping_date: date, status: :shipped)
    row(6)
    key = line.key
    assert_nothing_saved(Confirm::NotReady) { confirm }

    assert_difference(-> { Oroshi::Order.count }, 1) { confirm({ key => "add" }) }
    assert_equal [ 20, 1, 1 ], figures(existing)

    @scan = create(:oroshi_order_sheet_scan, :ready, shipping_date: date, layout: scan.layout)
    item = row(9)
    assert_no_difference(-> { Oroshi::Order.count }) { confirm({ key => "skip" }) }
    assert_nil item.reload.order_id
    assert_empty scan.reload.confirm_snapshot
  end

  test "a shipped or billed order is untouched even when replace is asked for" do
    existing = past_order(shipping_date: date, status: :shipped)
    row(6)
    before = existing.reload.attributes
    assert_nothing_saved(Confirm::NotReady) { confirm({ line.key => "replace" }) }
    receipt = Oroshi::PaymentReceipt.create!(buyer: buyer, total: 1, deposit_total: 1, deposit_date: date, deadline_date: date, issue_date: date)
    existing.update_columns(status: "confirmed", payment_receipt_id: receipt.id)
    assert_nothing_saved(Confirm::NotReady) { confirm({ line.key => "replace" }) }
    assert_equal before.except("status", "payment_receipt_id"), existing.reload.attributes.except("status", "payment_receipt_id")
  end

  test "bundled orders are saved last and ship free with the largest order of the sheet" do
    small, large = create_list(:oroshi_product_variation, 2, default_shipping_receptacle: receptacle, default_per_box: 10, shelf_life: 5)
    bundled = row(1, bundled: true)
    row(1, product_variation: small)
    main = row(9, product_variation: large)
    confirm
    assert_equal main.reload.order_id, bundled.reload.order.bundled_with_order_id
    assert_equal 0, bundled.order.shipping_cost
    assert_equal 9 * 105 + 3 * 300, main.order.shipping_cost
  end

  test "a bundled order joins an existing one, or pays its own way" do
    existing = past_order(shipping_date: date, product_variation: create(:oroshi_product_variation))
    item = row(1, bundled: true)
    confirm
    assert_equal existing, Oroshi::Order.find(item.reload.order.bundled_with_order_id)

    @scan = create(:oroshi_order_sheet_scan, :ready, shipping_date: date + 1, layout: scan.layout)
    item = row(1, bundled: true)
    confirm
    assert_nil item.reload.order.bundled_with_order_id
    assert_equal 105 + 300, item.order.shipping_cost
  end

  test "a second confirm is refused and makes nothing" do
    row
    stale = Oroshi::OrderSheetScan.find(scan.id)
    digest = plan.digest
    confirm(digest: digest)
    assert_no_difference -> { Oroshi::Order.count } do
      assert_raises(Confirm::AlreadyConfirmed) { confirm(digest: digest, scan: stale) }
    end
  end

  test "a changed row or order stops the confirm" do
    item = row
    digest = plan.digest
    item.update!(quantity: 30)
    assert_nothing_saved(Confirm::PlanChanged) { confirm(digest: digest) }

    digest = plan.digest
    past_order(shipping_date: date)
    assert_nothing_saved(Confirm::PlanChanged) { confirm(digest: digest) }
    assert_nothing_saved(Confirm::PlanChanged) { confirm(digest: nil) }
  end

  test "blockers, other states and archived scans stop the confirm" do
    row(nil)
    assert_nothing_saved(Confirm::NotReady) { confirm }
    scan.items.first.update!(quantity: 1)
    %w[pending processing failed].each do |status|
      scan.update!(status: status)
      assert_nothing_saved(Confirm::NotReady) { confirm }
    end
    scan.update!(status: "ready_for_review", archived_at: Time.current)
    assert_nothing_saved(Confirm::NotReady) { confirm }
  end

  test "one refused order rolls back everything and is named" do
    other = create(:oroshi_product_variation, handle: "商品B", default_shipping_receptacle: receptacle, default_per_box: 10, shelf_life: 5)
    existing = past_order(shipping_date: date)
    row(6)
    row(1, product_variation: other)
    refused = ActiveRecord::RecordInvalid.new(Oroshi::Order.new.tap(&:validate))
    Confirm.any_instance.stubs(:create).raises(refused) # after the replacement was saved
    error = assert_nothing_saved(Confirm::InvalidOrder) { confirm }
    assert_equal [ 20, 1, 1 ], figures(existing), "the replaced order went back too"
    assert_match "卸先A / 商品B", error.message
  end

  test "learning runs after the orders are saved and its failure changes nothing" do
    item = row
    Oroshi::OrderSheets::RuleLearner.expects(:call).once.with { scan.reload.confirmed? && item.reload.order_id }.raises("卸先A")
    log = StringIO.new
    Rails.stubs(:logger).returns(ActiveSupport::Logger.new(log))
    assert_difference(-> { Oroshi::Order.count }, 1) { assert confirm.confirmed? }
    assert_includes log.string, "learning failed: RuntimeError"
    assert_not_includes log.string.force_encoding(Encoding::UTF_8), "learning failed: RuntimeError: "
  end

  test "a queue problem does not fail a confirm, and a refused confirm teaches nothing" do
    Oroshi::OrderSheetLearnJob.expects(:perform_later).never
    row
    assert_nothing_saved(Confirm::PlanChanged) { confirm(digest: "x") }
    Oroshi::OrderSheetLearnJob.unstub(:perform_later)
    Oroshi::OrderSheetLearnJob.stubs(:perform_later).raises(ActiveRecord::ConnectionNotEstablished)
    assert confirm.confirmed?
  end
end
