# frozen_string_literal: true

require "test_helper"

class Oroshi::OrderSheets::DefaultLayoutTest < ActiveSupport::TestCase
  Default = Oroshi::OrderSheets::DefaultLayout

  def assert_valid_grid(grid)
    assert_empty Oroshi::OrderSheets::LayoutGrid.new(grid).errors
  end

  test "nothing to draw without an active variation" do
    create(:oroshi_product_variation, active: false)
    assert_nil Default.call
  end

  test "all active variations when nothing was ordered, listing active buyers then blanks" do
    variation = create(:oroshi_product_variation)
    buyer = create(:oroshi_buyer)
    result = Default.call

    assert_valid_grid result.grid
    assert_equal 0, result.left_out
    section = Oroshi::OrderSheets::LayoutGrid.new(result.grid).sections.sole
    assert_equal variation.id, section["product_variation_id"]
    assert_equal 11, section["rows"].size
    assert_includes section["rows"].map { |r| r["buyer_id"] }, buyer.id
    assert_nil section["rows"].last["label"]
  end

  test "ordered variations only, with their buyers first" do
    order = create(:oroshi_order, shipping_date: 3.days.ago.to_date)
    unused = create(:oroshi_product_variation)
    sections = Oroshi::OrderSheets::LayoutGrid.new(Default.call.grid).sections

    assert_equal [ order.product_variation_id ], sections.map { |s| s["product_variation_id"] }
    assert_not_includes sections.map { |s| s["product_variation_id"] }, unused.id
    assert_equal order.buyer_id, sections.first["rows"].first["buyer_id"]
  end

  test "stops at seven columns and says how many were left out" do
    first = create(:oroshi_product_variation)
    15.times { |i| first.dup.tap { |v| v.assign_attributes(handle: "v#{i}", name: "商品変種#{i}") }.save!(validate: false) }
    result = Default.call

    assert_valid_grid result.grid
    assert_equal 2, result.left_out
    assert_equal 7, result.grid["pairs"]
    assert_equal 14, Oroshi::OrderSheets::LayoutGrid.new(result.grid).sections.size
  end
end
