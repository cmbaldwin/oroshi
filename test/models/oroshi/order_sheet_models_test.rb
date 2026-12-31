# frozen_string_literal: true

require "test_helper"

class Oroshi::OrderSheetModelsTest < ActiveSupport::TestCase
  test "factories are valid" do
    %i[oroshi_order_sheet_layout oroshi_order_sheet_scan oroshi_order_sheet_scan_item oroshi_order_sheet_reading
       oroshi_order_sheet_rule].each { |name| assert create(name).persisted?, name }
    %i[ready confirmed failed].each { |trait| assert create(:oroshi_order_sheet_scan, trait).persisted? }
    %i[buyer_alias product_mapping].each { |trait| assert create(:oroshi_order_sheet_rule, trait).persisted? }
  end

  test "JSON columns default to empty values" do
    scan = Oroshi::OrderSheetScan.new
    assert_equal [ [], {}, {}, [] ], [ scan.excluded_sections, scan.raw_extraction, scan.meta, scan.confirm_snapshot ]
    assert_not_same Oroshi::OrderSheetScan.new.meta, scan.meta
  end

  # --- Layouts -----------------------------------------------------------------

  test "layout version is required, unique and like v3" do
    create(:oroshi_order_sheet_layout, version: "v3")
    [ nil, "3", "v0", "v3\nx", "v3" ].each do |version|
      assert_not build(:oroshi_order_sheet_layout, version: version).valid?, version.inspect
    end
  end

  test "only one layout is active, by validation and by index" do
    first = create(:oroshi_order_sheet_layout, :active)
    second = create(:oroshi_order_sheet_layout)
    create(:oroshi_order_sheet_layout) # several inactive ones are fine
    assert_equal first, Oroshi::OrderSheetLayout.current
    assert_not second.update(active: true)
    assert_raises(ActiveRecord::RecordNotUnique) { second.update_column(:active, true) }
  end

  test "an archived layout cannot be active" do
    assert_not build(:oroshi_order_sheet_layout, :active, archived_at: Time.current).valid?
  end

  test "the grid is locked once the layout is active or scanned" do
    draft = create(:oroshi_order_sheet_layout)
    assert draft.update(grid: draft.grid.merge("rows" => 20))

    create(:oroshi_order_sheet_scan, layout: draft)
    assert_not draft.update(grid: draft.grid.merge("rows" => 24))
    assert draft.errors.of_kind?(:grid, :locked)

    active = create(:oroshi_order_sheet_layout, :active)
    assert active.locked?
    assert_not active.update(grid: {})
    assert active.reload.update(name: "新しい名前")
  end

  # --- Scans -------------------------------------------------------------------

  test "a scan needs a file and a known status" do
    assert_not Oroshi::OrderSheetScan.new.valid?
    assert_not build(:oroshi_order_sheet_scan, status: "unknown").valid?
    assert_not build(:oroshi_order_sheet_scan, date_source: "guess").valid?
  end

  test "deleting a scan removes its rows and readings but not the orders" do
    item = create(:oroshi_order_sheet_scan_item, order: create(:oroshi_order))
    create(:oroshi_order_sheet_reading, scan: item.scan)
    assert_no_difference -> { Oroshi::Order.count } do
      assert_difference [ "Oroshi::OrderSheetScanItem.count", "Oroshi::OrderSheetReading.count" ], -1 do
        item.scan.destroy!
      end
    end
  end

  test "deleting an order keeps the scanned row" do
    item = create(:oroshi_order_sheet_scan_item, order: create(:oroshi_order))
    item.order.destroy!
    assert_nil item.reload.order_id
  end

  # --- Rows and readings ---------------------------------------------------------

  test "row limits" do
    { quantity: [ -1, 100_000 ], pack_size: [ 0, 1000, 1.5 ], confidence: [ -0.1, 1.1 ],
      cell: [ "0:1", "2", "2:1; x", "" ], buyer_label: [ "あ" * 201 ],
      order_overrides: [ { "status" => "shipped" }, "x" ] }.each do |attribute, values|
      values.each do |value|
        assert_not build(:oroshi_order_sheet_scan_item, attribute => value).valid?, "#{attribute}=#{value.inspect}"
      end
    end
    assert build(:oroshi_order_sheet_scan_item, quantity: nil, pack_size: nil, confidence: nil, cell: nil, buyer: nil,
                                                product_variation: nil, order_overrides: { sale_price_per_item: 100 }).valid?
  end

  test "a reading never changes" do
    reading = create(:oroshi_order_sheet_reading)
    assert_raises(ActiveRecord::ReadOnlyRecord) { reading.update!(rows: []) }
  end

  # --- Rules -------------------------------------------------------------------

  test "rule metadata must fit the category" do
    buyer = create(:oroshi_buyer)
    variation = create(:oroshi_product_variation)
    bad = {
      "extraction" => [ { "buyer_id" => buyer.id } ],
      "buyer_alias" => [ {}, { "aliases" => [], "buyer_id" => buyer.id }, { "aliases" => [ "A店" ] },
                         { "aliases" => "A店", "buyer_id" => buyer.id }, { "aliases" => [ "A店" ], "buyer_id" => 0 } ],
      "product_mapping" => [ { "product_variation_id" => variation.id }, { "variant" => "大" },
                             { "variant" => "大", "product_variation_id" => variation.id, "price" => 1 } ],
      "other" => [ {} ]
    }
    bad.each do |category, list|
      list.each do |metadata|
        assert_not build(:oroshi_order_sheet_rule, category: category, metadata: metadata).valid?, "#{category} #{metadata}"
      end
    end
    assert_not build(:oroshi_order_sheet_rule, instruction: "").valid?
  end

  test "rules in effect are active, visible and ordered by priority" do
    learned = create(:oroshi_order_sheet_rule, origin: "learned", priority: 200)
    manual = create(:oroshi_order_sheet_rule)
    create(:oroshi_order_sheet_rule, active: false)
    create(:oroshi_order_sheet_rule, hidden_at: Time.current)
    assert_equal [ manual, learned ], Oroshi::OrderSheetRule.in_effect.to_a
  end
end
