# frozen_string_literal: true

module Oroshi
  module Documents
    class Dashboard
      # 在庫表: product inventories manufactured in the window, with their orders and open requests.
      class ProductionInventory < Production
        private

        def template
          "production_inventory"
        end

        def build_data
          zones = products_by_zone.filter_map do |zone, zone_products|
            blocks = zone_products.filter_map do |product|
              rows = product.product_variations.flat_map do |variation|
                Array(grouped_inventories[variation]).map { |inventory| inventory_row(variation, inventory) }
              end
              { name: product.name, units: product.units, rows: rows } if rows.any?
            end
            { name: zone_label(zone), products: blocks } if blocks.any?
          end
          { meta: document_meta(doc_t(:kind)), zones: zones }
        end

        def inventory_row(variation, inventory)
          ordered = inventory.orders.reject { |o| template_order_ids.include?(o.id) }.sum { |o| o.item_quantity.to_i }
          open_requests = inventory.production_requests.reject(&:completed?)
                                   .sum { |r| [ r.request_quantity.to_i - r.fulfilled_quantity.to_i, 0 ].max }
          { variation: variation_label(variation), manufacture: short_date(inventory.manufacture_date),
            expiration: short_date(inventory.expiration_date), shelf: shelf_life(inventory),
            quantity: number(inventory.quantity), freight: number(inventory.freight_quantity),
            ordered: number(ordered), balance: number(inventory.quantity.to_i - ordered),
            requested: open_requests.positive? ? number(open_requests) : nil }
        end

        def template_order_ids
          @template_order_ids ||= Oroshi::OrderTemplate.pluck(:order_id).to_set
        end

        def csv_tables
          rows = data[:zones].flat_map do |zone|
            zone[:products].flat_map do |product|
              product[:rows].map do |r|
                [ zone[:name], product[:name], r[:variation], r[:manufacture], r[:expiration], r[:quantity],
                  r[:freight], r[:ordered], r[:balance], r[:requested], product[:units] ]
              end
            end
          end
          [ [ %w[ゾーン 商品 商品変種 製造日 賞味期限 在庫数 箱数 注文数 差 依頼残 単位], rows ] ]
        end
      end
    end
  end
end
