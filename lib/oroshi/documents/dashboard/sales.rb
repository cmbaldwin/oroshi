# frozen_string_literal: true

module Oroshi
  module Documents
    class Dashboard
      # 単価記載: every buyer's orders with unit price and subtotal.
      class Sales < Dashboard
        public

        # Same columns as the dashboard's existing CSV export.
        def to_csv
          "\uFEFF#{Oroshi::OrderDashboardCsv.sales(orders)}"
        end

        private

        def template
          "sales"
        end

        def orders
          @orders ||= Oroshi::Order.non_template.where(shipping_date: @date)
                                   .includes(:buyer, :product, :product_variation)
                                   .to_a
                                   .sort_by { |o| [ o.buyer.associated_system_id.to_s, o.product.name.to_s, o.product_variation.name.to_s ] }
        end

        def build_data
          buyers = orders.group_by(&:buyer).map do |buyer, buyer_orders|
            rows = buyer_orders.map do |order|
              { product: order.product.name, variation: order.product_variation.name,
                quantity: number(order.item_quantity), units: order.product.units,
                price: number(order.sale_price_per_item), revenue: yen(order.revenue),
                unpriced: order.sale_price_per_item.to_f.zero? }
            end
            { name: buyer.name, handle: buyer.handle, color: color(buyer.color), rows: rows,
              quantity: number(buyer_orders.sum { |o| o.item_quantity.to_f }),
              revenue: yen(buyer_orders.sum(&:revenue)), unpriced: rows.count { |r| r[:unpriced] } }
          end
          { meta: document_meta(doc_t(:kind)), buyers: buyers,
            totals: { count: orders.size, revenue: yen(orders.sum(&:revenue)),
                      unpriced: buyers.sum { |b| b[:unpriced] } } }
        end
      end
    end
  end
end
