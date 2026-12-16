# frozen_string_literal: true

require "test_helper"

# Regressions for the supply usage, production and product inventory screens.
class Oroshi::OrdersDashboardProductionFixesTest < ActionDispatch::IntegrationTest
  setup do
    sign_in create(:user, :admin)
    @date = Time.zone.today
  end

  test "supply usage counts an inventory shared by several orders once" do
    first = create(:oroshi_order, shipping_date: @date, item_quantity: 10, status: :confirmed)
    create(:oroshi_order, shipping_date: @date, item_quantity: 5, status: :confirmed,
                          product_variation: first.product_variation,
                          manufacture_date: first.manufacture_date, expiration_date: first.expiration_date)
    inventory = first.reload.product_inventory
    inventory.update_column(:quantity, 30)

    get oroshi_orders_order_product_inventories_path(@date)

    assert_response :success
    counts = controller.instance_variable_get(:@product_inventories)[first.product][first.product_variation]
    assert_equal [ 15, 30 ], counts
  end

  test "new inventory modal opens for a variation without shelf life" do
    variation = create(:oroshi_product_variation)
    variation.update_column(:shelf_life, nil)

    get new_oroshi_product_inventory_path(product_variation: variation.id, manufacture_date: @date)

    assert_response :success
    assert_includes response.body, 'type="date"'
  end

  test "production tables render when a variation has no shelf life" do
    order = create(:oroshi_order, shipping_date: @date)
    order.product_variation.update_column(:shelf_life, nil)

    %w[manufacture_date_production shipping_date_production].each do |view|
      get oroshi_orders_order_production_view_path(@date, view)

      assert_response :success
    end
  end

  test "product inventory tab says there is no inventory when empty" do
    get oroshi_orders_order_production_view_path(@date, "product_inventory")

    assert_response :success
    assert_includes response.body, I18n.t("oroshi.orders.dashboard.production.no_product_inventory",
                                          date: I18n.l(@date, format: :long))
  end

  test "production request form offers a status select and shows the chosen receptacle" do
    request = create(:oroshi_production_request)
    other_receptacle = create(:oroshi_shipping_receptacle, name: "別の容器箱")
    request.update_columns(shipping_receptacle_id: other_receptacle.id)

    get edit_oroshi_production_request_path(request)

    assert_response :success
    assert_includes response.body, "別の容器箱"
    assert_includes response.body, 'name="production_request[status]"'

    patch oroshi_production_request_path(request), params: { production_request: { status: "completed" } },
                                                   as: :turbo_stream
    assert_predicate request.reload, :completed?
  end
end
