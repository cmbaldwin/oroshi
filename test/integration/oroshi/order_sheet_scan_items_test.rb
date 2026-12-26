# frozen_string_literal: true

require "test_helper"
require_relative "../../support/order_sheet_world"

class Oroshi::OrderSheetScanItemsTest < ActionDispatch::IntegrationTest
  include OrderSheetWorld

  setup do
    build_order_sheet_world
    sign_in create(:user, :admin)
  end

  def items_path(**) = oroshi_order_sheet_scan_order_sheet_scan_items_path(scan, **)
  def item_path(item, scan: self.scan) = oroshi_order_sheet_scan_order_sheet_scan_item_path(scan, item)
  def save(item, as: :turbo_stream, **fields) = patch(item_path(item), params: { items: { item.id => fields } }, as: as)
  def selected(field) = css_select("select[name$='[#{field}]'] option[selected]").map { |option| option["value"].to_i }

  # `as:` would JSON-encode; send the form the way Turbo does.
  def patch(path, params:, as: nil) = super(path, params: params, headers: (as ? { "Accept" => "text/vnd.turbo-stream.html" } : {}))

  test "a new row in a cell is filled from the sheet: buyer, variation and 1" do
    get oroshi_new_order_sheet_scan_order_sheet_scan_item_path(scan, cell: "2:1")
    assert_select "turbo-frame#order_sheet_dialog input[data-sheet-autofocus][value='1']"
    assert_equal [ buyer.id ], selected("buyer_id")
    assert_equal [ variation.id ], selected("product_variation_id")
    assert_select "form#sheet_rows_form button[type=submit]", 1
  end

  test "a section for a whole product suggests what the buyer ordered last" do
    usual = create(:oroshi_product_variation, product: variation.product, handle: "商品A 500g", default_per_box: 20)
    scan.layout.update_column(:grid, grid.deep_merge("cells" => { "1:1" => { "product_variation_id" => nil } }))
    get oroshi_new_order_sheet_scan_order_sheet_scan_item_path(scan, cell: "2:1")
    assert_empty selected("product_variation_id")
    past_order(product_variation: usual)
    get oroshi_new_order_sheet_scan_order_sheet_scan_item_path(scan, cell: "2:1")
    assert_equal [ usual.id ], selected("product_variation_id")
    assert_equal({ "10" => variation.id, "20" => usual.id }, JSON.parse(css_select("fieldset[data-packs]").first["data-packs"]))
  end

  test "creating puts the row last in the cell's own section" do
    row
    post items_path, params: { cell: "2:2", items: { new: { quantity: "4", buyer_id: buyer.id, product_variation_id: variation.id, section_key: "s_boxes" } } }
    assert_redirected_to oroshi_order_sheet_scan_path(scan)
    created = scan.items.reload.last
    assert_equal [ "2:2", "s_items", 4, false, nil ], [ created.cell, created.section_key, created.quantity.to_i, created.needs_review, created.reading_uid ]
  end

  test "a row without a place takes its section from the form, if it exists" do
    { "s_items" => "s_items", "invented" => nil }.each do |given, expected|
      post items_path, params: { items: { new: { quantity: "4", section_key: given } } }
      created = scan.items.reload.last
      assert_equal [ nil, expected ], [ created.cell, created.section_key ]
    end
  end

  test "the dialog holds every row of the cell and one save changes them all" do
    first = row(1, needs_review: true)
    second = row(2, needs_review: true)
    elsewhere = row(3, cell: "3:1")
    get oroshi_edit_order_sheet_scan_order_sheet_scan_item_path(scan, first)
    assert_select "fieldset.sheet-fields", 2
    patch item_path(first), params: { items: { first.id => { quantity: "5" }, second.id => { quantity: "6", bundled: "1" }, elsewhere.id => { quantity: "99" } } }, as: :turbo_stream
    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_select "turbo-stream[action=replace][target=order_sheet_grid]"
    assert_equal [ 5, 6, 3 ], [ first, second, elsewhere ].map { |item| item.reload.quantity.to_i }
    assert_equal [ false, false ], [ first.needs_review, second.needs_review ]
    assert second.bundled
  end

  test "invalid input changes nothing and shows the form again" do
    first = row(1)
    second = row(2)
    patch item_path(first), params: { items: { first.id => { quantity: "5" }, second.id => { quantity: "abc", order_overrides: { sale_price_per_item: "-1" } } } }, as: :turbo_stream
    assert_response :unprocessable_entity
    assert_equal "text/html", response.media_type
    assert_select "turbo-frame#order_sheet_dialog .alert-danger", 1
    assert_equal [ 1, 2 ], [ first, second ].map { |item| item.reload.quantity.to_i }
  end

  test "order settings: empty ones go, unknown ones are ignored, a method follows the buyer" do
    item = row
    other = create(:oroshi_buyer, shipping_methods: [])
    other.shipping_methods.reload.clear
    save item, order_overrides: { shipping_method_id: shipping_method.id, sale_price_per_item: "80", expiration_date: "", note: "x" }
    assert_equal({ "shipping_method_id" => shipping_method.id.to_s, "sale_price_per_item" => "80" }, item.reload.order_overrides)
    save item, buyer_id: other.id, order_overrides: { shipping_method_id: shipping_method.id, sale_price_per_item: "80" }
    assert_equal({ "sale_price_per_item" => "80" }, item.reload.order_overrides)
  end

  test "a buyer or variation that is gone leaves the row unfinished instead of failing" do
    item = row
    save item, buyer_id: "0", product_variation_id: "999999999"
    assert_response :success
    assert_equal [ :buyer_missing, :variation_missing ], item.reload.problems
  end

  test "revert brings the reading back" do
    item = row(9, reading_uid: "r1", order_overrides: { "sale_price_per_item" => "5" }, skip: true)
    create(:oroshi_order_sheet_reading, scan: scan, rows: [ { "uid" => "r1", "cell" => "2:1", "section_key" => "s_boxes", "quantity" => 3, "pack_size" => nil,
                                                            "needs_review" => true, "skip" => false, "bundled" => false, "buyer_id" => buyer.id,
                                                            "product_variation_id" => 0, "id" => 1, "order_id" => 5 } ])
    get oroshi_edit_order_sheet_scan_order_sheet_scan_item_path(scan, item)
    assert_select "form#sheet_revert_#{item.id}"
    post oroshi_revert_order_sheet_scan_order_sheet_scan_item_path(scan, item)
    item.reload
    assert_equal [ 3, true, false, {}, buyer, nil, nil ],
                 [ item.quantity.to_i, item.needs_review, item.skip, item.order_overrides, item.buyer, item.product_variation, item.order_id ]
  end

  test "a row typed by hand has nothing to revert to" do
    item = row
    get oroshi_edit_order_sheet_scan_order_sheet_scan_item_path(scan, item)
    assert_select "form#sheet_revert_#{item.id}", 0
    post oroshi_revert_order_sheet_scan_order_sheet_scan_item_path(scan, item)
    assert_response :not_found
  end

  test "delete removes one row" do
    item = row
    kept = row
    delete item_path(item)
    assert_equal [ kept ], scan.items.reload.to_a
  end

  test "typing a row into a failed sheet opens it for review" do
    scan.update!(status: "failed", error_code: "timeout")
    get oroshi_order_sheet_scan_path(scan)
    assert_select "#sheet_cell_2_1"
    post items_path, params: { cell: "2:1", items: { new: { quantity: "4", buyer_id: buyer.id, product_variation_id: variation.id } } },
                     headers: { "Accept" => "text/vnd.turbo-stream.html" }
    assert_select "turbo-stream[action=refresh]"
    assert_equal [ "ready_for_review", nil ], [ scan.reload.status, scan.error_code ]
  end

  test "confirmed and archived sheets refuse every change" do
    item = row(3)
    [ { status: "confirmed" }, { status: "ready_for_review", archived_at: Time.current }, { status: "processing", archived_at: nil } ].each do |state|
      scan.update!(state)
      requests = [ -> { get oroshi_new_order_sheet_scan_order_sheet_scan_item_path(scan) }, -> { get oroshi_edit_order_sheet_scan_order_sheet_scan_item_path(scan, item) },
                   -> { post items_path, params: { items: { new: { quantity: 1 } } } }, -> { save item, quantity: 9 },
                   -> { post oroshi_revert_order_sheet_scan_order_sheet_scan_item_path(scan, item) }, -> { delete item_path(item) } ]
      requests.each do |request|
        instance_exec(&request)
        assert_response :unprocessable_entity
        assert_select "turbo-frame#order_sheet_dialog .alert-warning"
      end
    end
    assert_equal [ item ], scan.items.reload.to_a
    assert_equal 3, item.reload.quantity
  end

  test "a row is only reached through its own scan" do
    stranger = create(:oroshi_order_sheet_scan_item, scan: create(:oroshi_order_sheet_scan, :ready, layout: scan.layout))
    delete item_path(stranger)
    assert_response :not_found
    assert Oroshi::OrderSheetScanItem.exists?(stranger.id)
  end
end
