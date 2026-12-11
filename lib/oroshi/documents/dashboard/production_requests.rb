# frozen_string_literal: true

module Oroshi
  module Documents
    class Dashboard
      # 製造依頼: open and finished production requests for inventories made in the window.
      class ProductionRequests < Production
        private

        def template
          "production_requests"
        end

        def build_data
          zones = products_by_zone.filter_map do |zone, zone_products|
            blocks = zone_products.filter_map do |product|
              rows = product.product_variations.flat_map do |variation|
                Array(grouped_inventories[variation]).flat_map do |inventory|
                  inventory.production_requests.sort_by(&:id).map { |request| request_row(variation, inventory, request) }
                end
              end
              { name: product.name, units: product.units, rows: rows } if rows.any?
            end
            { name: zone_label(zone), products: blocks } if blocks.any?
          end
          all_rows = zones.flat_map { |z| z[:products].flat_map { |p| p[:rows] } }
          { meta: document_meta(doc_t(:kind)),
            zones: zones,
            summary: { count: all_rows.size,
                       open: all_rows.count { |r| r[:status_key] != "completed" },
                       requested: number(all_rows.sum { |r| r[:requested].to_f }),
                       fulfilled: number(all_rows.sum { |r| r[:fulfilled].to_f }) } }
        end

        def request_row(variation, inventory, request)
          { variation: variation_label(variation), inventory: inventory_text(inventory),
            requested: number(request.request_quantity), fulfilled: number(request.fulfilled_quantity),
            remaining: number([ request.request_quantity.to_i - request.fulfilled_quantity.to_i, 0 ].max),
            status_key: request.status,
            status: I18n.t("oroshi.orders.documents.request_status.#{request.status}"),
            zone: request.production_zone&.name, receptacle: request.shipping_receptacle&.name }
        end

        def csv_tables
          rows = data[:zones].flat_map do |zone|
            zone[:products].flat_map do |product|
              product[:rows].map do |r|
                [ zone[:name], product[:name], r[:variation], r[:inventory], r[:requested], r[:fulfilled],
                  r[:remaining], r[:status], r[:zone], r[:receptacle] ]
              end
            end
          end
          [ [ %w[ゾーン 商品 商品変種 在庫 依頼数 完了数 残数 状態 製造ゾーン 容器], rows ] ]
        end
      end
    end
  end
end
