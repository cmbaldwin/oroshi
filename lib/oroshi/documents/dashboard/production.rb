# frozen_string_literal: true

module Oroshi
  module Documents
    class Dashboard
      # Shared loading for the 製造表 documents: the shipping date plus the following two
      # days, products grouped by production zone (as on the dashboard's 製造表 tab).
      class Production < Dashboard
        private

        def query_dates
          @date..(@date + 2.days)
        end

        def dates
          query_dates.to_a
        end

        def orders
          @orders ||= Oroshi::Order.non_template.where(shipping_date: query_dates)
                                   .includes(:product_inventory,
                                             product_variation: %i[supply_type supply_type_variations product])
                                   .to_a
        end

        def products
          @products ||= Oroshi::Product.with_product_variations.by_product_variation_count
                                       .includes(product_variations: %i[product supply_type supply_type_variations
                                                                        production_zones default_shipping_receptacle])
                                       .to_a
        end

        # Inventories made in the window, plus those the window's orders draw from.
        def grouped_inventories
          @grouped_inventories ||= begin
            ids = orders.filter_map(&:product_inventory_id)
            Oroshi::ProductInventory.by_manufacture_date(query_dates).or(Oroshi::ProductInventory.where(id: ids))
                                    .includes(:orders, :product_variation,
                                              production_requests: %i[production_zone shipping_receptacle])
                                    .order(:manufacture_date, :expiration_date)
                                    .group_by(&:product_variation)
          end
        end

        # [[zone label, [products]], ...]
        def products_by_zone
          products.group_by do |product|
            product.product_variations.flat_map { |pv| pv.production_zones.map(&:name) }.uniq.join(", ")
          end.to_a
        end

        def zone_label(zone)
          name = zone.presence || "—"
          name.downcase.include?(doc_format(:zone_word)) ? name : I18n.t("oroshi.documents.formats.zone", name: name)
        end

        # Readable form of ProductVariation#production_supply_name (which carries HTML and blanks).
        def supply_name(variation)
          supply_variations = variation.supply_type_variations.map(&:name).compact_blank
          name = [ variation.region&.name, variation.supply_type&.name ].compact_blank.join(" · ")
          return name if supply_variations.none?

          I18n.t("oroshi.documents.formats.supply_with_variations",
                 name: name, variations: supply_variations.join(doc_format(:variation_separator)))
        end

        # ProductInventory#to_s / #to_short_s in the document locale.
        def shelf_life(inventory)
          I18n.t("oroshi.documents.formats.shelf_life", days: (inventory.expiration_date - inventory.manufacture_date).to_i)
        end

        def inventory_text(inventory)
          I18n.t("oroshi.documents.formats.inventory", date: I18n.l(inventory.manufacture_date, format: doc_format(:short)),
                                                       shelf_life: shelf_life(inventory))
        end

        def variation_label(variation)
          [ variation.name, variation.region&.name ].compact.join(" · ")
        end
      end
    end
  end
end
