# frozen_string_literal: true

require "test_helper"
require_relative "../../../support/order_sheet_world"

class Oroshi::OrderSheets::SheetMatrixTest < ActiveSupport::TestCase
  include OrderSheetWorld

  setup { build_order_sheet_world }

  def matrix = Oroshi::OrderSheets::SheetMatrix.new(scan.reload)

  test "lays the cells out as printed, with the rows written in them" do
    first = row(2)
    second = row(1)
    row(5, skip: true)
    table = matrix.rows
    assert_equal 5, table.size
    assert_equal %w[header header], table[0].map(&:kind)
    assert_equal [ 3, 0 ], table[0].map { |cell| cell.total.to_i }
    cell = table[1][0]
    assert_equal [ "2:1", "buyer", "卸先A", buyer.id, "s_boxes" ], [ cell.address, cell.kind, cell.label, cell.buyer_id, cell.section["key"] ]
    assert_equal [ first, second ], cell.items.first(2)
    assert_equal [ "特" ], table[2][0].markers
    assert_equal %w[blank none], table[3].map(&:kind)
    assert_empty matrix.not_placed
  end

  test "rows without a cell of this layout are listed apart" do
    lost = [ row(1, cell: nil), row(1, cell: "9:1"), row(1, cell: "1:1") ]
    assert_equal lost, matrix.not_placed
    assert_nil matrix.cell("9:1")
    assert_nil matrix.cell("1:1")
    assert_equal "4:1", matrix.cell("4:1").address
  end

  test "a wide header covers its columns" do
    wide = grid
    wide["cells"]["1:1"]["span"] = 2
    wide["cells"].delete("1:2")
    scan.layout.update_column(:grid, wide)
    assert_equal [ [ "header", 2 ] ], matrix.rows[0].map { |cell| [ cell.kind, cell.span ] }
  end

  test "a scan without a layout has no table and nothing is placed" do
    item = row
    scan.update!(layout: nil)
    assert_empty matrix.rows
    assert_equal [ item ], matrix.not_placed
  end
end
