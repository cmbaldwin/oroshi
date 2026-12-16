# frozen_string_literal: true

require "csv"

# Builds the CSV exports for the orders dashboard tabs (shipping, sales, revenue).
module Oroshi
  class OrderDashboardCsv
    # Headers and filenames follow I18n.locale; callers prepend the UTF-8 BOM.
    VIEWS = %w[shipping sales revenue].freeze

    class << self
      def shipping(orders)
        orders = sorted(orders)
        rows = orders.map do |order|
          [ order.shipping_organization.name, order.buyer.handle, order.product.name,
            order.product_variation.handle, order.shipping_method.name,
            order.item_quantity, order.freight_quantity ]
        end
        to_csv(header(:shipping), rows)
      end

      def sales(orders)
        orders = sorted(orders)
        rows = orders.map do |order|
          [ order.buyer.handle, order.product.name, order.product_variation.handle,
            order.item_quantity, amount(order.sale_price_per_item), amount(order.revenue) ]
        end
        to_csv(header(:sales), rows)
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
        to_csv(header(:revenue), rows)
      end

      def filename(view, date)
        raise KeyError, "Unknown dashboard CSV: #{view}" unless VIEWS.include?(view.to_s)

        "#{I18n.t("oroshi.orders.dashboard.shared.order_view_nav.#{view}")}_#{date}.csv"
      end

      def header(key)
        I18n.t("oroshi.documents.csv_headers.#{key}").dup # copy: callers may insert columns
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
        [ I18n.t("oroshi.documents.common.total"), nil, nil, orders.sum(&:item_quantity), nil,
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
