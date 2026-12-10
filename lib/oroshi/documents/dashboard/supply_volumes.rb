# frozen_string_literal: true

module Oroshi
  module Documents
    class Dashboard
      # 供給量: supply volume needed per region/product/variation for the day's orders,
      # and ordered vs. inventoried quantities per product variation.
      class SupplyVolumes < Dashboard
        UNSET_REGION = "未設定地域"

        private

        def template
          "supply_volumes"
        end

        def orders
          @orders ||= Oroshi::Order.non_template.where(shipping_date: @date)
                                   .includes(:product_inventory,
                                             product_variation: [ { product: :supply_type },
                                                                  { supply_type_variations: :supply_type } ])
                                   .to_a
        end

        def build_data
          { meta: document_meta("供給量"), regions: regions, inventories: inventories }
        end

        def regions
          orders.group_by { |order| order.product_variation.region&.name || UNSET_REGION }.sort_by(&:first)
                .map do |region, region_orders|
            products = region_orders.group_by(&:product).map do |product, product_orders|
              adjustment = product.supply_loss_adjustment.to_f
              variations = product_orders.group_by(&:product_variation).map do |variation, variation_orders|
                volume = variation_orders.sum { |o| variation.primary_content_volume.to_f * o.item_quantity.to_f }
                { name: variation.name, supply_variations: variation.supply_type_variations.map(&:to_s),
                  volume: number((volume * adjustment).round(1)) }
              end
              { name: product.name, supply_type: product.supply_type&.name, units: product.supply_type&.units,
                total: number(variations.sum { |v| v[:volume].to_f }.round(1)), variations: variations }
            end
            { name: region, products: products }
          end
        end

        def inventories
          orders.group_by(&:product).map do |product, product_orders|
            rows = product_orders.group_by(&:product_variation).map do |variation, variation_orders|
              ordered = variation_orders.sum { |o| o.item_quantity.to_i }
              stock = variation_orders.filter_map(&:product_inventory).uniq.sum { |inv| inv.quantity.to_i }
              { name: variation.name, region: variation.region&.name, ordered: ordered, stock: stock,
                balance: stock - ordered }
            end
            { name: product.name, units: product.units, rows: rows }
          end
        end

        def csv_tables
          volumes = data[:regions].flat_map do |region|
            region[:products].flat_map do |product|
              product[:variations].map do |v|
                [ region[:name], product[:name], product[:supply_type], v[:name], v[:supply_variations].join(" / "),
                  v[:volume], product[:units] ]
              end
            end
          end
          stock = data[:inventories].flat_map do |product|
            product[:rows].map { |r| [ product[:name], r[:name], r[:ordered], r[:stock], r[:balance], product[:units] ] }
          end
          [ [ %w[地域 商品 供給種類 商品変種 供給変種 供給量 単位], volumes ],
            [ %w[商品 商品変種 注文数 在庫数 差 単位], stock ] ]
        end
      end
    end
  end
end
