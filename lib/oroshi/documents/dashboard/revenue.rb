# frozen_string_literal: true

module Oroshi
  module Documents
    class Dashboard
      # 収入・計算: revenue, expenses and profit per product / variation / order, plus the
      # buyers' and shipping methods' daily costs. Honours the dashboard filters.
      class Revenue < Dashboard
        public

        # Same columns as the dashboard's existing CSV export.
        def to_csv
          "\uFEFF#{Oroshi::OrderDashboardCsv.revenue(orders)}"
        end

        private

        def template
          "revenue"
        end

        def orders
          @orders ||= filtered_orders(Oroshi::Order.non_template.where(shipping_date: @date))
                      .includes(:buyer, :product, :product_variation, shipping_method: :shipping_organization)
                      .to_a
        end

        def build_data
          buyers = orders.map(&:buyer).uniq
          shipping_methods = orders.map(&:shipping_method).uniq
          buyer_costs = buyers.sum { |b| b.daily_cost.to_f }
          method_costs = shipping_methods.sum { |m| m.daily_cost.to_f }
          income = orders.sum(&:revenue_minus_handling)
          expenses = orders.sum(&:expenses)
          profit = orders.sum(&:total)

          { meta: document_meta(doc_t(:kind)),
            summary: { income: yen(income), expenses: yen(expenses), extra: yen(buyer_costs + method_costs),
                       total: yen(profit - buyer_costs - method_costs) },
            products: products,
            buyer_costs: buyers.sort_by { |b| b.associated_system_id.to_s }
                               .map { |b| { name: b.handle, color: color(b.color), cost: yen(b.daily_cost) } },
            buyer_costs_total: yen(buyer_costs),
            method_costs: shipping_methods.reject { |m| m.daily_cost.to_f.zero? }
                                          .map { |m| { name: "#{m.shipping_organization&.name} #{m.name}".strip, cost: yen(m.daily_cost) } },
            method_costs_total: yen(method_costs) }
        end

        def products
          orders.group_by(&:product).sort_by { |product, _| product.name.to_s }.map do |product, product_orders|
            variations = product_orders.group_by(&:product_variation).map do |variation, variation_orders|
              { name: variation.name,
                rows: variation_orders.sort_by { |o| o.buyer.associated_system_id.to_s }.map { |o| order_row(o) },
                totals: totals(variation_orders) }
            end
            { name: product.name, units: product.units, variations: variations, totals: totals(product_orders) }
          end
        end

        def order_row(order)
          { buyer: order.buyer.handle, color: color(order.buyer.color),
            quantity: number(order.item_quantity), price: number(order.sale_price_per_item),
            income: yen(order.revenue_minus_handling), materials: yen(order.materials_cost),
            shipping: yen(order.shipping_cost), adjustment: yen(order.adjustment), profit: yen(order.total) }
        end

        def totals(list)
          { quantity: number(list.sum { |o| o.item_quantity.to_f }), income: yen(list.sum(&:revenue_minus_handling)),
            materials: yen(list.sum { |o| o.materials_cost.to_f }), shipping: yen(list.sum { |o| o.shipping_cost.to_f }),
            adjustment: yen(list.sum { |o| o.adjustment.to_f }), profit: yen(list.sum(&:total)) }
        end
      end
    end
  end
end
