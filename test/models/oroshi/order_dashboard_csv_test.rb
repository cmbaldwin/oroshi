# frozen_string_literal: true

require "test_helper"
require "csv"

class Oroshi::OrderDashboardCsvTest < ActiveSupport::TestCase
  setup do
    @shipping_organization = create(:oroshi_shipping_organization)
    @buyer = create(:oroshi_buyer, handle: "卸先ハンドル")
    @shipping_method = create(:oroshi_shipping_method,
                              name: "出荷方法名",
                              shipping_organization: @shipping_organization,
                              buyers: [ @buyer ])
    @product_variation = create(:oroshi_product_variation)
    @order = create(:oroshi_order,
                    buyer: @buyer,
                    shipping_method: @shipping_method,
                    product_variation: @product_variation,
                    shipping_date: Time.zone.today,
                    item_quantity: 20,
                    freight_quantity: 2,
                    sale_price_per_item: 100)
  end

  test "shipping csv has header and order row" do
    rows = CSV.parse(Oroshi::OrderDashboardCsv.shipping([ @order ]))

    assert_equal %w[出荷先 卸先 商品 規格 出荷方法 個数 荷物数], rows.first
    assert_equal @shipping_organization.name, rows.second[0]
    assert_equal "卸先ハンドル", rows.second[1]
    assert_equal @order.product.name, rows.second[2]
    assert_equal @product_variation.handle, rows.second[3]
    assert_equal "出荷方法名", rows.second[4]
    assert_equal "20", rows.second[5]
    assert_equal "2", rows.second[6]
  end

  test "sales csv has unit price and subtotal" do
    rows = CSV.parse(Oroshi::OrderDashboardCsv.sales([ @order ]))

    assert_equal %w[卸先 商品 規格 個数 単価 小計], rows.first
    assert_equal "卸先ハンドル", rows.second[0]
    assert_equal "20", rows.second[3]
    assert_equal "100", rows.second[4]
    assert_equal "2000", rows.second[5]
  end

  test "revenue csv has expenses, profit, and a total row" do
    rows = CSV.parse(Oroshi::OrderDashboardCsv.revenue([ @order ]))

    assert_equal %w[卸先 商品 規格 個数 単価 売上 材料費 送料 調整 経費 利益], rows.first
    assert_equal "2000", rows.second[5]
    assert_equal @order.materials_cost.round.to_s, rows.second[6]
    assert_equal @order.shipping_cost.round.to_s, rows.second[7]
    assert_equal @order.total.round.to_s, rows.second[10]

    totals = rows.last
    assert_equal "合計", totals[0]
    assert_equal @order.total.round.to_s, totals[10]
  end

  test "filename uses the document name and date" do
    date = Date.new(2026, 12, 9)

    assert_equal "出荷表_2026-12-09.csv", Oroshi::OrderDashboardCsv.filename("shipping", date)
    assert_equal "単価記載_2026-12-09.csv", Oroshi::OrderDashboardCsv.filename("sales", date)
    assert_equal "収入・計算_2026-12-09.csv", Oroshi::OrderDashboardCsv.filename("revenue", date)
  end

  test "headers, totals label and filename follow the locale" do
    I18n.with_locale(:en) do
      shipping = CSV.parse(Oroshi::OrderDashboardCsv.shipping([ @order ]))
      revenue = CSV.parse(Oroshi::OrderDashboardCsv.revenue([ @order ]))

      assert_equal "Freight quantity", shipping.first.last
      assert_equal "Buyer", revenue.first.first
      assert_equal "Total", revenue.last.first
      assert_no_match(/\p{Han}|\p{Hiragana}|\p{Katakana}/, Oroshi::OrderDashboardCsv.filename("shipping", Date.new(2026, 12, 9)))
    end
  end
end
