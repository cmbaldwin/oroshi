# frozen_string_literal: true

# Rows of one scan, edited in the review page's dialog. One form holds all rows written
# in a cell. Always load rows through the scan.
class Oroshi::OrderSheetScanItemsController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess

  FIELDS = %i[quantity pack_size variant_label bundled skip].freeze
  # What a revert takes back from the reading.
  READ_FIELDS = %w[cell section_key buyer_label variant_label raw_handwriting review_note quantity pack_size confidence
                   bundled needs_review skip].freeze

  before_action :set_scan
  before_action :require_editable, only: %i[new edit]

  # ?cell=2:1 for a row in that cell, without it for a row that has no place on the sheet.
  def new
    cell = matrix.cell(params[:cell].to_s)
    section = cell&.section
    row = @scan.items.new(cell: cell&.address, section_key: section&.dig("key"), quantity: 1,
                          buyer: Oroshi::Buyer.active.find_by(id: cell&.buyer_id))
    row.product_variation_id = usual_variation_id(section, row.buyer_id)
    @rows = [ row ]
    load_form
  end

  def edit
    @rows = rows_beside(@scan.items.find(params[:id]))
    load_form
  end

  def create
    change_rows(:new) do
      cell = matrix.cell(params[:cell].to_s)
      row = @scan.items.new(cell: cell&.address, section_key: cell&.section&.dig("key"),
                            position: @scan.items.maximum(:position).to_i + 1)
      assign(row, given_rows["new"])
      [ row ]
    end
  end

  # Saves every row of the cell that the form held.
  def update
    change_rows(:edit) do
      rows = rows_beside(@scan.items.find(params[:id])).select { |row| given_rows.key?(row.id.to_s) }
      rows.each { |row| assign(row, given_rows[row.id.to_s]) }
    end
  end

  def destroy
    change_rows(:edit) do
      @scan.items.find(params[:id]).destroy!
      []
    end
  end

  # Back to what the AI read, without the operator's changes.
  def revert
    change_rows(:edit) do
      row = @scan.items.find(params[:id])
      read = @scan.readings.order(:id).last&.rows.to_a.find { |found| row.reading_uid && found["uid"] == row.reading_uid }
      raise ActiveRecord::RecordNotFound unless read

      row.assign_attributes(read.slice(*READ_FIELDS).merge("order_overrides" => {}))
      row.buyer = Oroshi::Buyer.find_by(id: read["buyer_id"])
      row.product_variation = Oroshi::ProductVariation.find_by(id: read["product_variation_id"])
      [ row ]
    end
  end

  private

  def set_scan
    @scan = Oroshi::OrderSheetScan.find(params[:order_sheet_scan_id])
  end

  def require_editable
    render_closed unless helpers.order_sheet_editable?(@scan)
  end

  def render_closed
    render :closed, status: :unprocessable_entity, formats: :html
  end

  def matrix = @matrix ||= Oroshi::OrderSheets::SheetMatrix.new(@scan)

  # Yields with the scan locked, so that nothing changes under a confirm; the block
  # returns the rows to save.
  def change_rows(form)
    state = @scan.with_lock do
      next :closed unless helpers.order_sheet_editable?(@scan)

      @rows = yield
      next :invalid unless @rows.map(&:valid?).all?

      @rows.each(&:save!)
      @reopened = @scan.failed? && @rows.any?
      @scan.update!(status: "ready_for_review", error_code: nil) if @reopened
      :saved
    end
    respond_to_change(state, form)
  end

  def respond_to_change(state, form)
    return render_closed if state == :closed

    if state == :invalid
      load_form
      return render(form, status: :unprocessable_entity, formats: :html)
    end

    @matrix = nil
    respond_to do |format|
      format.turbo_stream { render :saved, locals: { matrix: matrix } }
      format.html { redirect_to order_sheet_scan_path(@scan), status: :see_other }
    end
  end

  # All rows in the same cell; a row without a place stands alone.
  def rows_beside(row)
    return [ row ] unless row.cell && matrix.cell(row.cell)

    @scan.items.where(cell: row.cell).to_a
  end

  # { row id or "new" => fields }
  def given_rows
    @given_rows ||= begin
      given = params[:items]
      given.is_a?(ActionController::Parameters) ? given.to_unsafe_h.select { |_, fields| fields.is_a?(Hash) } : {}
    end
  end

  def assign(row, given)
    given = ActionController::Parameters.new(given || {})
    row.assign_attributes(given.permit(*FIELDS))
    row.buyer = Oroshi::Buyer.find_by(id: given[:buyer_id].to_s) if given.key?(:buyer_id)
    row.product_variation = Oroshi::ProductVariation.find_by(id: given[:product_variation_id].to_s) if given.key?(:product_variation_id)
    # A row in a cell belongs to that cell's section.
    row.section_key = given[:section_key].presence_in(matrix.sections.keys) if given.key?(:section_key) && matrix.cell(row.cell).nil?
    row.order_overrides = overrides(row, given) if given.key?(:order_overrides)
    row.needs_review = false
  end

  # A method the (new) buyer cannot use is dropped rather than kept out of sight.
  def overrides(row, given)
    set = given.permit(order_overrides: Oroshi::OrderSheetScanItem::OVERRIDE_KEYS)[:order_overrides].to_h.compact_blank
    method_id = set["shipping_method_id"].to_i
    set.delete("shipping_method_id") unless row.buyer&.shipping_methods&.any? { |method| method.id == method_id }
    set
  end

  # --- Form -----------------------------------------------------------------------

  def load_form
    @section = matrix.sections[@rows.first.section_key]
    @buyers = Oroshi::Buyer.active.order(:handle).to_a
    @variations = Oroshi::ProductVariation.active.joins(:product).includes(:product).order("oroshi_products.position", :product_id, :id).to_a
    @receptacles = Oroshi::ShippingReceptacle.active.order(:handle).to_a
  end

  # The section's own variation, else the buyer's latest of its product, else its only one.
  def usual_variation_id(section, buyer_id)
    return unless section
    return section["product_variation_id"] if section["product_variation_id"]

    ids = Oroshi::ProductVariation.active.where(product_id: section["product_id"]).ids
    latest = Oroshi::Order.non_template.where(buyer_id: buyer_id, product_variation_id: ids).where.not(shipping_date: nil)
                          .order(shipping_date: :desc, id: :desc).pick(:product_variation_id)
    latest || (ids.first if ids.one?)
  end
end
