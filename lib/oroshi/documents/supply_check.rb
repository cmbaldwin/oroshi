# frozen_string_literal: true

module Oroshi
  module Documents
    # 供給・受入チェック表: intake inspection form, one page per subregion and reception time.
    class SupplyCheck < Base
      # @param supply_date [String, Date]
      # @param subregion_ids [Array] Carmen subregion ids
      # @param supply_reception_time_ids [Array, String]
      def initialize(supply_date, subregion_ids, supply_reception_time_ids, paper: nil)
        @supply_date = Oroshi::SupplyDate.find_by!(date: supply_date)
        @subregion_ids = Array(subregion_ids).flatten.compact_blank
        @supply_reception_times = Oroshi::SupplyReceptionTime.where(id: supply_reception_time_ids).to_a
        super(paper: paper)
      end

      private

      def template
        "supply_check"
      end

      def build_data
        { meta: meta(kind: doc_t(:kind), title: doc_t(:kind), date: doc_date(@supply_date.date)),
          pages: pages }
      end

      def pages
        @subregion_ids.flat_map do |subregion_id|
          organizations = supplier_organizations(subregion_id)
          @supply_reception_times.filter_map do |reception_time|
            next unless supplies.any? { |supply| supply.supply_reception_time_id == reception_time.id }

            { subregion: organizations.first&.subregion&.name.to_s,
              time: reception_time.time_qualifier.to_s,
              organizations: organizations.map { |organization| organization_data(organization, reception_time) } }
          end
        end
      end

      def supplier_organizations(subregion_id)
        ordered = @supply_date.supplier_organizations.where(subregion_id: subregion_id).includes(:suppliers).to_a
                              .uniq.sort_by { |organization| -organization.suppliers.size }
        free_entry = Oroshi::SupplierOrganization.where(subregion_id: subregion_id, free_entry: true).to_a
        (ordered + free_entry).uniq
      end

      def supplies
        @supplies ||= @supply_date.supplies.includes(supply_type_variation: :supply_type).to_a
      end

      def organization_data(organization, reception_time)
        suppliers = organization.suppliers.active.includes(:supply_type_variations).sort_by(&:supplier_number)
        time_supplies = supplies.select { |supply| supply.supply_reception_time_id == reception_time.id }
        { micro_region: organization.micro_region.to_s,
          free_entry: organization.free_entry ? true : false,
          totals: suppliers.size < 2 ? [] : organization_totals(suppliers, time_supplies),
          suppliers: suppliers.map { |supplier| supplier_data(supplier, organization, time_supplies) } }
      end

      def organization_totals(suppliers, time_supplies)
        supplier_ids = suppliers.map(&:id)
        time_supplies.select { |supply| supplier_ids.include?(supply.supplier_id) }
                     .group_by(&:supply_type_variation)
                     .sort_by { |variation, _| variation_order(variation) }
                     .filter_map do |variation, list|
          total = list.sum(&:quantity)
          { variation: variation.to_s, quantity: number(total), units: variation.units } if total.positive?
        end
      end

      def supplier_data(supplier, organization, time_supplies)
        own = time_supplies.select { |supply| supply.supplier_id == supplier.id }
        total = own.sum(&:quantity)
        liquid_total = own.select { |supply| supply.supply_type_variation.supply_type.liquid }.sum(&:quantity)
        { number: supplier.circled_number || supplier.supplier_number.to_s,
          short_name: supplier.short_name.presence || supplier.company_name.to_s,
          inactive: !organization.free_entry && total.zero?,
          no_liquid: liquid_total.zero?,
          buckets: buckets(own) }
      end

      def buckets(own)
        own.group_by(&:supply_type_variation)
           .sort_by { |variation, _| variation_order(variation) }
           .filter_map do |variation, list|
          quantities = list.map(&:quantity).select(&:positive?)
          next if quantities.empty?

          { variation: variation.to_s, quantities: quantities.map { |quantity| number(quantity) } }
        end
      end

      def variation_order(variation)
        [ variation.supply_type.position.to_i, variation.position.to_i, variation.id ]
      end
    end
  end
end
