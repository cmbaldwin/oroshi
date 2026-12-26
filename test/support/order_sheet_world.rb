# frozen_string_literal: true

require_relative "order_sheet_reading_helpers"

# One buyer, one method, one variation (10 per box, 4 boxes per freight unit, 14 days),
# a layout with a section in boxes and one in items, and a scan ready for review.
module OrderSheetWorld
  attr_reader :buyer, :shipping_method, :receptacle, :variation, :scan, :date

  def build_order_sheet_world
    @date = Date.new(2026, 7, 10)
    @receptacle = create(:oroshi_shipping_receptacle, cost: 50, default_freight_bundle_quantity: 4)
    @variation = create(:oroshi_product_variation, handle: "商品A 1kg", default_shipping_receptacle: receptacle,
                                                   default_per_box: 10, shelf_life: 14)
    @buyer = create(:oroshi_buyer, handle: "卸先A", handling_cost: 5, optional_cost: 7, shipping_methods: [])
    @organization = create(:oroshi_shipping_organization)
    @buyer.shipping_methods.reload.clear # the factory links methods of its own to any buyer
    @shipping_method = add_method(per_shipping_receptacle_cost: 100, per_freight_unit_cost: 300)
    @scan = create(:oroshi_order_sheet_scan, :ready, shipping_date: date, layout: create(:oroshi_order_sheet_layout, :active, grid: grid))
  end

  def grid
    header = { "type" => "header", "span" => 1, "rows_until" => nil, "product_id" => variation.product_id,
               "product_variation_id" => variation.id, "skip" => false }
    cell = { "type" => "buyer", "label" => "卸先A", "buyer_id" => buyer.id, "markers" => [] }
    { "rows" => 5, "pairs" => 2, "paper" => "a4", "orientation" => "landscape",
      "cells" => {
        "1:1" => header.merge("key" => "s_boxes", "label" => "商品A 箱", "quantity_unit" => "receptacle"),
        "2:1" => cell, "3:1" => cell.merge("markers" => [ "特" ]), "4:1" => { "type" => "blank" },
        "1:2" => header.merge("key" => "s_items", "label" => "商品A 個", "quantity_unit" => "item"),
        "2:2" => cell, "3:2" => { "type" => "blank" }
      } }
  end

  def row(quantity = 3, **attributes)
    create(:oroshi_order_sheet_scan_item, scan: scan, buyer: buyer, product_variation: variation, cell: "2:1",
                                          section_key: "s_boxes", quantity: quantity, **attributes)
  end

  def add_method(buyers: [ buyer ], **attributes)
    create(:oroshi_shipping_method, buyers: buyers, shipping_organization: @organization, **attributes)
  end

  # A real order; dates relative to its shipping date.
  def past_order(shipping_date: date - 7, arrives: 2, made: -1, keeps: 20, **attributes)
    create(:oroshi_order, buyer: buyer, product_variation: variation, shipping_receptacle: receptacle,
                          shipping_method: shipping_method, shipping_date: shipping_date, arrival_date: shipping_date + arrives,
                          manufacture_date: shipping_date + made, expiration_date: shipping_date + made + keeps,
                          status: :confirmed, sale_price_per_item: 120, note: "前回のメモ", adjustment: 9, **attributes)
  end

  def template(**attributes)
    past_order(is_order_template: true, **attributes)
  end

  def plan(choices = {}) = Oroshi::OrderSheets::Plan.new(Oroshi::OrderSheetScan.find(scan.id), choices: choices)

  def line(choices = {})
    lines = plan(choices).lines
    assert_equal 1, lines.size
    lines.first
  end
end
