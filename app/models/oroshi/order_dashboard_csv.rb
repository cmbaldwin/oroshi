# frozen_string_literal: true

require "csv"

# Builds the CSV exports for the orders dashboard tabs (shipping, sales, revenue).
module Oroshi
  class OrderDashboardCsv
    FILENAME_PREFIXES = {
      "shipping" => "出荷表",
      "sales" => "単価記載",
      "revenue" => "収入・計算"
    }.freeze

    SHIPPING_HEADER = %w[出荷先 卸先 商品 規格 出荷方法 個数 箱数].freeze
    SALES_HEADER = %w[卸先 商品 規格 個数 単価 小計].freeze
    REVENUE_HEADER = %w[卸先 商品 規格 個数 単価 売上 材料費 送料 調整 経費 利益].freeze

    class << self
      def shipping(orders)
        orders = sorted(orders)
        rows = orders.map do |order|
          [ order.shipping_organization.name, order.buyer.handle, order.product.name,
            order.product_variation.handle, order.shipping_method.name,
            order.item_quantity, order.freight_quantity ]
        end
        to_csv(SHIPPING_HEADER, rows)
      end

      def sales(orders)
        orders = sorted(orders)
        rows = orders.map do |order|
          [ order.buyer.handle, order.product.name, order.product_variation.handle,
            order.item_quantity, amount(order.sale_price_per_item), amount(order.revenue) ]
        end
        to_csv(SALES_HEADER, rows)
      end

      def revenue(orders)
        orders = sorted(orders)
        rows = orders.map do |order|
          [ order.buyer.handle, order.product.name, order.product_variation.handle,
            order.item_quantity, amount(order.sale_price_per_item), amount(order.revenue),
            amount(order.materials_cost), amount(order.shipping_cost), amount(order.adjustment),
            amount(order.expenses), amount(order.total) ]
        end
        rows << revenue_totals(orders)
        to_csv(REVENUE_HEADER, rows)
      end

      def filename(view, date)
        "#{FILENAME_PREFIXES.fetch(view)}_#{date}.csv"
      end

      private

      def sorted(orders)
        orders.to_a.sort_by do |order|
          [ order.shipping_organization.name.to_s, order.buyer.associated_system_id.to_s,
            order.product.name.to_s ]
        end
      end

      def amount(value)
        value.to_f.round
      end

      def revenue_totals(orders)
        [ "合計", nil, nil, orders.sum(&:item_quantity), nil,
          amount(orders.sum(&:revenue)), amount(orders.sum(&:materials_cost)),
          amount(orders.sum(&:shipping_cost)), amount(orders.sum(&:adjustment)),
          amount(orders.sum(&:expenses)), amount(orders.sum(&:total)) ]
      end

      def to_csv(header, rows)
        ::CSV.generate do |csv|
          csv << header
          rows.each { |row| csv << row }
        end
      end
    end
  end
end
