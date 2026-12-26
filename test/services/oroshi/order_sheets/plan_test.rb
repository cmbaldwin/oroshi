# frozen_string_literal: true

require "test_helper"
require_relative "../../../support/order_sheet_world"

# Money tests: which orders a sheet becomes, and with which figures.
class Oroshi::OrderSheets::PlanTest < ActiveSupport::TestCase
  include OrderSheetWorld

  setup { build_order_sheet_world }

  def quantities(line) = line.quantities.values

  # --- Where each value comes from -------------------------------------------------

  test "with no history the variation and buyer settings fill the order" do
    row(3)
    line = self.line
    order = line.order
    assert_equal :defaults, line.fill.source
    assert_equal [ buyer, variation, receptacle, shipping_method ],
                 [ order.buyer, order.product_variation, order.shipping_receptacle, order.shipping_method ]
    assert_equal [ date, date + 1, date, date + 14 ],
                 [ order.shipping_date, order.arrival_date, order.manufacture_date, order.expiration_date ]
    assert_equal [ 0, false, false, 0, nil ], [ order.sale_price_per_item, order.add_buyer_optional_cost,
                                                order.bundled_shipping_receptacle, order.adjustment, order.note ]
    assert order.confirmed?
    assert_empty line.blockers
    assert_equal [ :no_price ], line.warnings
    assert order.valid?
  end

  test "the last order fills what the sheet does not say, never its note, adjustment or links" do
    other = create(:oroshi_shipping_receptacle, default_freight_bundle_quantity: 1)
    past_order(shipping_date: date - 30, sale_price_per_item: 1)
    past_order(shipping_receptacle: other, add_buyer_optional_cost: true, bundled_shipping_receptacle: true)
    row(3, pack_size: 6)
    line = self.line
    order = line.order
    assert_equal :last_order, line.fill.source
    assert_equal [ other, shipping_method, 120.0, true, true ],
                 [ order.shipping_receptacle, order.shipping_method, order.sale_price_per_item,
                   order.add_buyer_optional_cost, order.bundled_shipping_receptacle ]
    assert_equal [ date + 2, date - 1, date + 19 ], [ order.arrival_date, order.manufacture_date, order.expiration_date ]
    assert_equal [ 0, nil, nil, nil ], [ order.adjustment, order.note, order.payment_receipt_id, order.bundled_with_order_id ]
    assert_empty line.warnings
  end

  test "of two last orders on one day the later one counts" do
    past_order(sale_price_per_item: 100)
    past_order(sale_price_per_item: 200)
    row
    assert_equal 200, line.order.sale_price_per_item
  end

  test "the newest template wins over the last order and is not itself an order" do
    template(sale_price_per_item: 70)
    template(sale_price_per_item: 80, arrives: 3, made: 0, keeps: 5, shipping_date: date)
    past_order(shipping_date: date - 1, add_buyer_optional_cost: true)
    row
    line = self.line
    assert_equal :template, line.fill.source
    assert_equal "create", line.action
    assert_equal [ 80, false, date + 3, date, date + 5 ],
                 [ line.order.sale_price_per_item, line.order.add_buyer_optional_cost, line.order.arrival_date,
                   line.order.manufacture_date, line.order.expiration_date ]
  end

  test "a template without a price falls back to the last price" do
    template(sale_price_per_item: 0)
    past_order
    row
    assert_equal 120, line.order.sale_price_per_item
  end

  test "an order that shared a box does not make a lone order box-free" do
    main = past_order(shipping_date: date - 8)
    past_order(bundled_with_order_id: main.id, bundled_shipping_receptacle: true)
    row
    assert_not line.order.bundled_shipping_receptacle
  end

  test "overrides on the row win" do
    template
    other = create(:oroshi_shipping_receptacle, default_freight_bundle_quantity: 2)
    method = add_method
    row(3, pack_size: 5, order_overrides: { "shipping_method_id" => method.id.to_s, "shipping_receptacle_id" => other.id.to_s,
                                            "expiration_date" => (date + 3).iso8601, "sale_price_per_item" => "0" })
    line = self.line
    assert_equal [ method, other, date + 3, 0 ], [ line.order.shipping_method, line.order.shipping_receptacle,
                                                   line.order.expiration_date, line.order.sale_price_per_item ]
    assert_equal [ 15, 3, 2 ], quantities(line)
    assert_equal [ :no_price ], line.warnings
  end

  # --- Shipping method and expiry block when nobody knows -----------------------------

  test "several methods and no history blocks until one is picked" do
    second = add_method
    item = row
    assert_equal [ :pick_shipping_method ], line.blockers
    item.update!(order_overrides: { "shipping_method_id" => second.id })
    assert_empty line.blockers
    assert_equal second, line.order.shipping_method
  end

  test "a past method that is inactive or no longer the buyer's is not used" do
    second = add_method
    past_order(shipping_method: second)
    row
    assert_equal second, line.order.shipping_method

    second.update!(active: false)
    assert_equal shipping_method, line.order.shipping_method, "the only one left"

    second.update!(active: true)
    second.buyers = []
    assert_equal shipping_method, line.order.shipping_method

    shipping_method.update!(active: false)
    assert_equal [ :pick_shipping_method ], line.blockers
  end

  test "an override for a method the buyer cannot use blocks instead of falling back" do
    stranger = add_method(buyers: [])
    row(3, order_overrides: { "shipping_method_id" => stranger.id })
    assert_includes line.blockers, :pick_shipping_method
  end

  test "no shelf life and no history blocks on the expiry date" do
    variation.update!(shelf_life: nil)
    item = row
    assert_equal [ :pick_expiration ], line.blockers
    item.update!(order_overrides: { "expiration_date" => date.iso8601 })
    assert_equal [ :expires_too_early ], line.blockers
    item.update!(order_overrides: { "expiration_date" => (date + 1).iso8601 })
    assert_empty line.blockers
  end

  # --- Quantities -------------------------------------------------------------------

  test "a section in boxes multiplies, a section in items rounds boxes up" do
    item = row(5)
    assert_equal [ 50, 5, 2 ], quantities(line)
    item.update!(section_key: "s_items", cell: "2:2", quantity: 41)
    assert_equal [ 41, 5, 2 ], quantities(line)
    item.update!(quantity: 40)
    assert_equal [ 40, 4, 1 ], quantities(line)
    item.update!(quantity: 1)
    assert_equal [ 1, 1, 1 ], quantities(line)
  end

  test "a pack size of its own changes the items per box; the variation's own does not" do
    item = row(3, pack_size: 8)
    assert_equal [ 24, 3, 1 ], quantities(line)
    item.update!(pack_size: 10)
    assert_equal [ 30, 3, 1 ], quantities(line)
  end

  test "rows of one buyer and variation are added up, in either unit" do
    row(2)
    row(1, cell: "3:1", pack_size: 8)
    row(5, section_key: "s_items", cell: "2:2")
    row(5, section_key: "s_items", cell: "3:2")
    line = self.line
    assert_equal 4, line.items.size
    assert_equal [ 20 + 8 + 10, 2 + 1 + 1, 1 ], quantities(line)
  end

  test "missing, zero and fractional quantities block" do
    { nil => :quantity_missing, 0 => :quantity_invalid, 1.5 => :quantity_invalid }.each do |quantity, code|
      item = row(quantity)
      assert_equal [ code ], line.blockers, quantity.inspect
      assert plan.blockers?
      item.destroy!
    end
  end

  test "an unknown box size blocks: no dimensions on the product or the box" do
    variation.update!(default_per_box: nil)
    variation.product.update!(exterior_height: 0)
    item = row
    assert_equal [ :per_box_unknown ], line.blockers
    variation.product.update_column(:exterior_height, nil)
    assert_equal [ :per_box_unknown ], line.blockers
    variation.product.update!(exterior_height: 1, exterior_width: 1, exterior_depth: 1)
    receptacle.update!(interior_height: 0)
    assert_equal [ :per_box_unknown ], line.blockers
    item.update!(pack_size: 6)
    assert_empty line.blockers
    assert_equal 18, line.quantities["item_quantity"]
  end

  test "a total too large for the database blocks" do
    22.times { row(99_999, pack_size: 999) }
    assert_equal [ :quantity_invalid ], line.blockers
  end

  # --- Which rows count ----------------------------------------------------------------

  test "skipped rows and excluded sections make no order" do
    row(3, skip: true)
    row(3, section_key: "s_items", cell: "2:2")
    scan.update!(excluded_sections: [ "s_items" ])
    assert_empty plan.lines
    assert_equal [ :no_rows ], plan.blockers
  end

  test "rows without buyer, variation or section block one by one" do
    row(3, buyer: nil)
    row(3, product_variation: nil)
    row(3, section_key: nil, cell: nil)
    assert_equal [ [ :buyer_missing ], [ :variation_missing ], [ :section_unknown ] ], plan.lines.map(&:blockers)
  end

  test "no date blocks and does not raise" do
    row
    scan.update!(shipping_date: nil)
    assert_equal [ :date_missing ], plan.blockers
    assert plan.blockers?
  end

  test "rows of one order with different settings conflict" do
    row(1, order_overrides: { "sale_price_per_item" => "100" })
    second = row(1, order_overrides: { "sale_price_per_item" => "200" })
    assert_equal [ :conflicting_rows ], line.blockers
    second.update!(order_overrides: { "sale_price_per_item" => "100" })
    assert_empty line.blockers
  end

  test "another box is another order" do
    other = create(:oroshi_shipping_receptacle)
    row(1, pack_size: 5)
    row(2, pack_size: 5, order_overrides: { "shipping_receptacle_id" => other.id })
    assert_equal [ receptacle, other ], plan.lines.map(&:receptacle)
    assert_empty plan.lines.flat_map(&:blockers)
  end

  # --- Orders that already exist that day --------------------------------------------------

  test "one open order is offered for replacement and keeps its own settings" do
    small = create(:oroshi_shipping_receptacle, default_freight_bundle_quantity: 1)
    existing = past_order(shipping_date: date, shipping_receptacle: small)
    row(3, pack_size: 6, order_overrides: { "shipping_receptacle_id" => receptacle.id })
    line = self.line
    assert_equal %w[replace add skip], line.options
    assert_equal [ "replace", existing ], [ line.action, line.target ]
    assert_equal [ 18, 3, 3 ], quantities(line), "freight follows the box the order keeps"
    assert_equal [ :overrides_ignored ], line.warnings
    added = self.line(line.key => "add")
    assert_equal [ 18, 3, 1 ], quantities(added)
    assert_not added.target.persisted?
    assert_nil self.line(line.key => "skip").target
  end

  test "a replacement needs no method or expiry of its own" do
    add_method
    past_order(shipping_date: date)
    shipping_method.update!(active: false)
    row
    assert_empty line.blockers
  end

  test "shipped, billed and repeated orders are never replaced and force a choice" do
    row
    existing = past_order(shipping_date: date)
    receipt = Oroshi::PaymentReceipt.create!(buyer: buyer, total: 1, deposit_total: 1, deposit_date: date, deadline_date: date, issue_date: date)
    { shipped: -> { existing.update!(status: :shipped) },
      billed: -> { existing.update!(status: :confirmed, payment_receipt: receipt) },
      several: -> { existing.update!(payment_receipt: nil) && past_order(shipping_date: date) } }.each do |name, change|
      change.call
      line = self.line
      assert_equal [ %w[add skip], nil, [ :choose_action ] ], [ line.options, line.action, line.blockers ], name
      assert_nil line.target
      assert_equal [ :choose_action ], self.line(line.key => "replace").blockers, "a replace choice is ignored (#{name})"
      assert_empty self.line(line.key => "add").blockers
      assert_empty self.line(line.key => "skip").blockers
    end
  end

  test "two lines never replace the same order" do
    past_order(shipping_date: date)
    row(1)
    row(2, bundled: true)
    assert_equal [ [ %w[add skip], nil ] ] * 2, plan.lines.map { |l| [ l.options, l.action ] }
  end

  test "orders of other days, buyers and templates are not existing orders" do
    past_order(shipping_date: date + 1)
    past_order(shipping_date: date, buyer: create(:oroshi_buyer))
    template(shipping_date: date)
    row
    assert_equal "create", line.action
  end

  test "orders from an earlier sheet of the date that are missing here are listed" do
    kept = past_order(shipping_date: date)
    other = create(:oroshi_product_variation, default_shipping_receptacle: receptacle)
    dropped = past_order(shipping_date: date, product_variation: other)
    past_order(shipping_date: date, product_variation: create(:oroshi_product_variation)) # not from a sheet
    earlier = create(:oroshi_order_sheet_scan, :confirmed, shipping_date: date, layout: scan.layout)
    [ kept, dropped ].each { |order| create(:oroshi_order_sheet_scan_item, scan: earlier, order: order) }
    row
    assert_equal [ dropped ], plan.missing_orders
    assert_equal [ earlier ], plan.confirmed_scans
  end

  test "other scans of the same file are found" do
    assert_empty plan.same_file_scans
    copy = create(:oroshi_order_sheet_scan, layout: scan.layout,
                                            file: { io: StringIO.new(scan.file.download), filename: "copy.pdf", content_type: "application/pdf" })
    assert_equal [ copy ], plan.same_file_scans
  end

  # --- Bundling --------------------------------------------------------------------------

  test "a bundled row joins the buyer's largest lone order: this sheet first, then existing" do
    small, large = create_list(:oroshi_product_variation, 2, default_shipping_receptacle: receptacle, default_per_box: 10, shelf_life: 5)
    existing = past_order(shipping_date: date, product_variation: create(:oroshi_product_variation), freight_quantity: 99)
    row(1, bundled: true)
    assert_equal existing, line.bundle_with

    row(1, product_variation: small)
    row(9, product_variation: large)
    lines = plan.lines
    assert_equal lines.last, lines.first.bundle_with
    assert_equal large, lines.first.bundle_with.product_variation
    assert_empty lines.first.blockers
  end

  test "a bundled row with nothing to join ships alone and says so" do
    main = past_order(shipping_date: date - 8)
    past_order(bundled_with_order_id: main.id, bundled_shipping_receptacle: true)
    other_method = add_method
    past_order(shipping_date: date, product_variation: create(:oroshi_product_variation), shipping_method: other_method)
    row(1, bundled: true)
    assert_nil line.bundle_with
    assert_equal [ :bundle_target_missing ], line.warnings
    assert_not line.order.bundled_shipping_receptacle
  end

  # --- Digest and cost ------------------------------------------------------------------------

  test "the digest is stable and follows rows, choices, orders and prices" do
    item = row
    existing = past_order(shipping_date: date)
    seen = [ plan.digest ]
    assert_equal seen.first, plan.digest
    seen << plan(line.key => "skip").digest
    seen << plan(line.key => "add").digest
    existing.touch
    seen << plan.digest
    item.update!(quantity: 4)
    seen << plan.digest
    scan.update!(shipping_date: date + 1)
    seen << plan.digest
    existing.update!(sale_price_per_item: 500)
    seen << plan.digest
    assert_equal seen, seen.uniq
  end

  test "templates and last orders are loaded once for all rows" do
    count = lambda do
      queries = 0
      counter = ->(*, payload) { queries += 1 if payload[:sql].match?(/ROW_NUMBER|oroshi_order_templates"? INNER JOIN/i) }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { plan }
      queries
    end
    row
    first = count.call
    create_list(:oroshi_product_variation, 4, default_shipping_receptacle: receptacle).each { |v| row(1, product_variation: v) }
    assert_equal [ 2, 2 ], [ first, count.call ]
  end
end
