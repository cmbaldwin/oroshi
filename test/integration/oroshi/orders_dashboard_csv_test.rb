# frozen_string_literal: true

require "test_helper"

class Oroshi::OrdersDashboardCsvTest < ActionDispatch::IntegrationTest
  setup do
    @admin = create(:user, :admin)
    sign_in @admin
    @date = Time.zone.today
    @order = create(:oroshi_order, shipping_date: @date)
  end

  test "shipping csv returns a BOM prefixed csv export" do
    get oroshi_orders_shipping_path(date: @date, format: :csv)

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_csv_body(%w[出荷先 卸先 商品 規格 出荷方法 個数 箱数])
  end

  test "sales csv returns a BOM prefixed csv export" do
    get oroshi_orders_sales_path(date: @date, format: :csv)

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_csv_body(%w[卸先 商品 規格 個数 単価 小計])
  end

  test "revenue csv returns a BOM prefixed csv export" do
    get oroshi_orders_revenue_path(date: @date, format: :csv)

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_csv_body(%w[卸先 商品 規格 個数 単価 売上])
  end

  test "dashboard tabs offer csv inside the document export list, with no print button" do
    { "shipping" => "shipping.csv", "sales" => "documents/sales.csv", "revenue" => "documents/revenue.csv",
      "supply_usage" => "documents/supply_volumes.csv" }.each do |view, csv|
      get public_send("oroshi_orders_#{view}_path", date: @date)

      assert_response :success
      assert_includes response.body, csv
      assert_includes response.body, 'name="paper"'
      assert_not_includes response.body, "window.print()"
    end
  end

  test "each production subtab offers its own document and csv" do
    %w[manufacture_date_production shipping_date_production production_request product_inventory]
      .zip(%w[production_manufacture production_shipping production_requests production_inventory])
      .each do |view, type|
        get oroshi_orders_order_production_view_path(@date, view)

        assert_response :success
        assert_includes response.body, "formaction=\"/oroshi/orders/#{@date}/documents/#{type}\""
        assert_includes response.body, "documents/#{type}.csv"
        assert_not_includes response.body, "window.print()"
      end
  end

  test "dashboard document csv exports" do
    Oroshi::Documents::Dashboard::TYPES.each_key do |type|
      get oroshi_orders_order_dashboard_document_path(@date, type, format: :csv)

      assert_response :success
      assert_equal "text/csv", response.media_type
      assert response.body.dup.force_encoding("UTF-8").start_with?("\uFEFF")
    end
  end

  private

  def assert_csv_body(expected_header_start)
    body = response.body.dup.force_encoding("UTF-8")

    assert body.start_with?("\uFEFF"), "expected the csv body to start with a UTF-8 BOM"

    header = body.delete_prefix("\uFEFF").lines.first.strip.split(",")
    assert_equal expected_header_start, header.first(expected_header_start.size)
  end
end
