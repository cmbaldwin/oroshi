# frozen_string_literal: true

module Oroshi
  module Documents
    class Dashboard
      # 製造日表 / 出荷日表: per product, a date × product variation grid of freight quantities
      # (net of inventory) and the supply volume still to produce.
      class ProductionMatrix < Production
        private

        def template
          "production_matrix"
        end

        def sort_key
          @document_type == "production_manufacture" ? :manufacture_date : :shipping_date
        end

        def by_manufacture?
          sort_key == :manufacture_date
        end

        def grouped_orders
          @grouped_orders ||= orders.group_by { |order| [ order.product_variation, order.public_send(sort_key)&.to_date ] }
        end

        def build_data
          grand = Hash.new(0)
          zones = products_by_zone.filter_map do |zone, zone_products|
            blocks = zone_products.filter_map { |product| product_block(product, grand) }
            { name: zone_label(zone), products: blocks } if blocks.any?
          end
          { meta: document_meta(doc_t(:kind)),
            date_label: doc_t(by_manufacture? ? :manufacture_date : :shipping_date),
            dates: dates.map { |d| short_date(d) },
            zones: zones,
            totals: grand.filter_map do |(name, units), volume|
              { name: name, units: units, volume: number(volume) } if volume.positive?
            end }
        end

        def product_block(product, grand)
          totals = Hash.new(0)
          regions = product.product_variations.group_by(&:region).map do |region, variations|
            ordered = variations.group_by(&:supply_type_variations).values.flatten
            { name: region&.name, variations: ordered }
          end
          columns = regions.flat_map { |r| r[:variations] }
          rows = dates.map do |date|
            { cells: columns.map { |variation| cell(variation, date, totals) } }
          end
          return nil if rows.all? { |r| r[:cells].all? { |c| c[:lines].empty? && c[:stock].blank? } }

          adjustment = product.supply_loss_adjustment.to_f
          units = product.supply_volume_units
          product_totals = totals.filter_map do |name, volume|
            adjusted = (volume * adjustment).ceil
            grand[[ name, units ]] += adjusted
            { name: name, volume: adjusted, units: units } unless adjusted.zero?
          end
          { name: product.name,
            regions: regions.map { |r| { name: r[:name], span: r[:variations].size } },
            variations: columns.map { |v| { handle: v.handle, name: v.name } },
            rows: rows,
            totals: product_totals }
        end

        def cell(variation, date, totals)
          by_inventory = (grouped_orders[[ variation, date ]] || []).group_by(&:product_inventory)
          return empty_cell(variation, date) if by_inventory.empty?

          lines = by_inventory.map do |inventory, inventory_orders|
            counts = inventory_orders.map(&:counts).transpose.map(&:sum)
            items = counts[0].to_f - inventory&.quantity.to_f
            totals[supply_name(variation)] += items * variation.primary_content_volume.to_f
            stock = inventory&.freight_quantity.to_f
            { label: inventory_label(inventory), freight: number(counts[2]),
              stock: stock.positive? ? number(stock) : nil,
              net: stock.positive? ? number(counts[2].to_f - stock) : nil }
          end
          { lines: lines, stock: nil }
        end

        # No orders: show inventory already made for that day (manufacture day after shipping).
        def empty_cell(variation, date)
          made_on = by_manufacture? ? date : date + 1.day
          stock = Array(grouped_inventories[variation]).select { |inv| inv.manufacture_date == made_on }
                                                        .filter_map do |inv|
            "#{inventory_label(inv)}: #{number(inv.freight_quantity)}" if inv.freight_quantity.to_f.positive?
          end
          { lines: [], stock: stock.join(" ").presence }
        end

        def inventory_label(inventory)
          return "—" if inventory.nil?

          by_manufacture? ? shelf_life(inventory) : inventory_text(inventory)
        end

        def csv_tables
          rows = []
          data[:zones].each do |zone|
            zone[:products].each do |product|
              product[:rows].each_with_index do |row, i|
                row[:cells].each_with_index do |cell, j|
                  variation = product[:variations][j]
                  cell[:lines].each do |line|
                    rows << [ zone[:name], product[:name], data[:dates][i], variation[:handle], variation[:name],
                              line[:label], line[:freight], line[:stock], line[:net] || line[:freight] ]
                  end
                end
              end
            end
          end
          [ [ [ "ゾーン", "商品", data[:date_label], "商品変種", "名称", "在庫", "箱数", "在庫箱数", "必要箱数" ], rows ] ]
        end
      end
    end
  end
end
