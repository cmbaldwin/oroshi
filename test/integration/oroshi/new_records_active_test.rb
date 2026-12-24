# frozen_string_literal: true

require "test_helper"

module Oroshi
  # The "new" popups have no active switch, so a new record must default to active;
  # otherwise it is rejected or hidden from the lists.
  class NewRecordsActiveTest < ActionDispatch::IntegrationTest
    setup { sign_in create(:user, :admin) }

    test "records created from a popup are active" do
      organization = create(:oroshi_supplier_organization)
      shipping_organization = create(:oroshi_shipping_organization)
      supply_type = create(:oroshi_supply_type)

      {
        supplier_organization: { entity_name: "新組織", entity_type: "company", country_id: 392, subregion_id: 5,
                                 invoice_number: "T1", fax: "1", free_entry: "0" },
        supplier: attributes_for(:oroshi_supplier).except(:active)
                                                  .merge(supplier_organization_id: organization.id),
        shipping_organization: { name: "新出荷組織", handle: "新" },
        shipping_method: attributes_for(:oroshi_shipping_method)
          .except(:active).merge(shipping_organization_id: shipping_organization.id),
        supply_type: { name: "新種類", handle: "新", units: "kg", position: 1, liquid: "0" },
        supply_type_variation: { name: "新変種", handle: "新", default_container_count: 1,
                                 supply_type_id: supply_type.id }
      }.each { |name, attributes| assert_created_active(name, attributes) }
    end

    private

    def assert_created_active(name, attributes)
      klass = "Oroshi::#{name.to_s.camelize}".constantize

      assert_difference -> { klass.active.count }, 1, "#{name} was not created as active" do
        post public_send(:"oroshi_#{name}s_path"), params: { "oroshi_#{name}": attributes }
      end
    end
  end
end
