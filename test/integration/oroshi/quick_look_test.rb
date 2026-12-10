# frozen_string_literal: true

require "test_helper"

class Oroshi::QuickLookTest < ActionDispatch::IntegrationTest
  setup do
    @admin = create(:user, :admin)
  end

  test "requires sign in" do
    get oroshi_quick_look_path
    assert_redirected_to new_user_session_path
  end

  test "supplier users are turned away" do
    sign_in create(:user, :supplier)
    get oroshi_quick_look_path
    assert_response :redirect
  end

  test "renders empty state with no data" do
    sign_in @admin
    get oroshi_quick_look_path
    assert_response :success
    assert_includes response.body, I18n.t("oroshi.quick_look.index.empty_title")
  end

  test "renders today's figures with data" do
    buyer = create(:oroshi_buyer, name: "QuickLook Buyer")
    create(:oroshi_order, buyer: buyer, status: :shipped, item_quantity: 10, sale_price_per_item: 500)
    create(:oroshi_order, buyer: buyer, status: :confirmed, item_quantity: 5, sale_price_per_item: 500)
    supply = create(:oroshi_supply, supply_date: create(:oroshi_supply_date, date: Time.zone.today), quantity: 42)

    sign_in @admin
    get oroshi_quick_look_path
    assert_response :success
    assert_includes response.body, "QuickLook Buyer"
    assert_includes response.body, "¥7,500"
    assert_includes response.body, supply.supply_type_variation.supply_type.name
    assert_select ".quick-look-chart", 2
  end

  test "renders in english and for an arbitrary date" do
    sign_in create(:user, :employee)
    get oroshi_quick_look_path(locale: :en, date: "2020-01-01")
    assert_response :success
    assert_includes response.body, "Overview"
  end

  test "orders without a status still count" do
    create(:oroshi_order, status: nil)
    assert_equal 1, Oroshi::QuickLook.new.order_count
  end

  test "service aggregates without loading records" do
    create(:oroshi_order, status: :shipped, item_quantity: 3, sale_price_per_item: 100)
    ql = Oroshi::QuickLook.new
    assert_equal 1, ql.order_count
    assert_equal 1, ql.shipped_count
    assert_in_delta 300.0, ql.revenue
    assert_equal 15, ql.revenue_series.size
    assert_equal 1, ql.buyers.first.size
  end
end
