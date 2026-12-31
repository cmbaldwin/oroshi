# frozen_string_literal: true

require "test_helper"

class Oroshi::OrderSheetLayoutsTest < ActionDispatch::IntegrationTest
  setup do
    sign_in create(:user, :admin)
    @layout = create(:oroshi_order_sheet_layout)
  end

  def save_grid(layout, grid, name: "新しい名前")
    patch oroshi_order_sheet_layout_path(layout), params: { name: name, grid: grid }.to_json,
                                                 headers: { "Content-Type" => "application/json", "Accept" => "application/json" }
  end

  test "a blank draft can be made, and one that cannot fit its paper cannot" do
    post oroshi_order_sheet_layouts_path, params: { order_sheet_layout: { rows: 24, pairs: 5, paper: "a4", orientation: "landscape" } }
    assert_redirected_to edit_oroshi_order_sheet_layout_path(Oroshi::OrderSheetLayout.last)

    assert_no_difference -> { Oroshi::OrderSheetLayout.count } do
      post oroshi_order_sheet_layouts_path, params: { order_sheet_layout: { rows: 44, pairs: 5, paper: "a4" } }
    end
    assert_response :unprocessable_entity
  end

  test "saving stores the whitelisted grid and returns section keys" do
    grid = @layout.grid.deep_dup
    grid["cells"]["1:1"].delete("key")
    grid["cells"]["1:1"]["html"] = "<b>"
    save_grid(@layout, grid)

    assert_response :success
    key = response.parsed_body.dig("grid", "cells", "1:1", "key")
    assert_equal key, @layout.reload.grid.dig("cells", "1:1", "key")
    assert_nil @layout.grid.dig("cells", "1:1", "html")
    assert_equal "新しい名前", @layout.name
  end

  test "an invalid or oversized grid is not stored" do
    grid = @layout.grid.deep_dup
    grid["cells"]["2:2"] = { "type" => "buyer", "label" => "卸先B" }
    save_grid(@layout, grid)
    assert_response :unprocessable_entity
    assert_equal [ [ "2:2", "orphan" ] ], response.parsed_body["errors"].map { |e| e.values_at("cell", "code") }
    assert_nil @layout.reload.grid.dig("cells", "2:2")

    save_grid(@layout, grid, name: "x" * 70.kilobytes)
    assert_response 413
  end

  test "publishing swaps the active layout, locks it, and copying gives the next version" do
    old = create(:oroshi_order_sheet_layout, :active)
    post publish_oroshi_order_sheet_layout_path(@layout)

    assert_equal @layout, Oroshi::OrderSheetLayout.current
    assert_not old.reload.active?
    save_grid(@layout, @layout.grid)
    assert_response :unprocessable_entity
    get edit_oroshi_order_sheet_layout_path(@layout)
    assert_response :success
    assert_select ".alert-info", /#{I18n.t("oroshi.order_sheets.layouts.locked")}/
    assert_select ".layout-editor", 0

    post copy_oroshi_order_sheet_layout_path(@layout)
    copy = Oroshi::OrderSheetLayout.last
    assert_redirected_to edit_oroshi_order_sheet_layout_path(copy)
    assert_equal [ @layout.grid, false ], [ copy.grid, copy.active ]
    assert_operator copy.version.delete("v").to_i, :>, @layout.version.delete("v").to_i
  end

  test "publishing validates again, and a lost race is reported" do
    Oroshi::Buyer.find(@layout.grid.dig("cells", "2:1", "buyer_id")).update!(active: false)
    post publish_oroshi_order_sheet_layout_path(@layout)
    assert_nil Oroshi::OrderSheetLayout.current
    get oroshi_order_sheet_layout_path(@layout)
    assert_select ".alert-warning", /#{I18n.t("oroshi.order_sheets.layouts.errors.inactive_buyer")}/

    Oroshi::Buyer.update_all(active: true)
    Oroshi::OrderSheetLayout.any_instance.stubs(:publish!).raises(ActiveRecord::RecordNotUnique)
    post publish_oroshi_order_sheet_layout_path(@layout)
    assert_equal I18n.t("oroshi.order_sheet_layouts.publish.race"), flash[:alert]
  end

  test "archive, restore and delete only what is safe" do
    active = create(:oroshi_order_sheet_layout, :active)
    post archive_oroshi_order_sheet_layout_path(active)
    assert_not active.reload.archived?
    delete oroshi_order_sheet_layout_path(active), params: { confirm_version: active.version }
    assert Oroshi::OrderSheetLayout.exists?(active.id)

    post archive_oroshi_order_sheet_layout_path(@layout)
    assert @layout.reload.archived?
    get oroshi_order_sheet_layouts_path(archived: 1)
    assert_select ".layout-row", 1
    post unarchive_oroshi_order_sheet_layout_path(@layout)

    delete oroshi_order_sheet_layout_path(@layout), params: { confirm_version: "nope" }
    assert Oroshi::OrderSheetLayout.exists?(@layout.id)
    delete oroshi_order_sheet_layout_path(@layout), params: { confirm_version: @layout.version }
    assert_not Oroshi::OrderSheetLayout.exists?(@layout.id)
  end

  test "build from data makes a draft, or says there are no products" do
    assert_difference -> { Oroshi::OrderSheetLayout.count } do
      post build_default_oroshi_order_sheet_layouts_path
    end
    assert_redirected_to edit_oroshi_order_sheet_layout_path(Oroshi::OrderSheetLayout.last)

    Oroshi::ProductVariation.update_all(active: false)
    assert_no_difference -> { Oroshi::OrderSheetLayout.count } do
      post build_default_oroshi_order_sheet_layouts_path
    end
    assert_equal I18n.t("oroshi.order_sheet_layouts.build_default.no_products"), flash[:alert]
  end

  test "screens render in both languages and print is a PDF" do
    %i[ja en].each do |locale|
      [ oroshi_order_sheet_layouts_path, oroshi_order_sheet_layout_path(@layout), new_oroshi_order_sheet_layout_path,
        edit_oroshi_order_sheet_layout_path(@layout) ].each do |path|
        get path, params: { locale: locale }
        assert_response :success, path
        assert_no_match(/translation missing|translation_missing/i, response.body, path)
      end
    end
    get print_oroshi_order_sheet_layout_path(@layout)
    assert_equal "application/pdf", response.media_type
  end
end
