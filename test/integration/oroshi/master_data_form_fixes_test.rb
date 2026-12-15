# frozen_string_literal: true

require "test_helper"

module Oroshi
  # Regressions for the master-data forms: prefecture/country round-trips, context
  # preselection, sort positions, category index pages and the subregion endpoint URL.
  class MasterDataFormFixesTest < ActionDispatch::IntegrationTest
    setup do
      @admin = create(:user, :admin)
      sign_in @admin
    end

    # --- S5 / S6: prefectures 01-09 and the saved country ------------------------------

    test "supplier organization form keeps a 01-09 prefecture through save and reload" do
      org = create(:oroshi_supplier_organization, subregion_id: 13)
      patch oroshi_supplier_organization_path(org),
            params: { autosave: true, oroshi_supplier_organization: { subregion_id: "1" } }
      assert_equal 1, org.reload.subregion_id

      get edit_oroshi_supplier_organization_path(org)
      assert_response :success
      assert_select "select[name='supplier_organization[subregion_id]'] option[selected][value='1']"
      assert_select "select[name='supplier_organization[country_id]'] option[selected][value='392']"
    end

    test "supplier organization form selects the saved country, not always Japan" do
      org = create(:oroshi_supplier_organization)
      org.update_columns(country_id: 840) # United States
      get edit_oroshi_supplier_organization_path(org)
      assert_select "select[name='supplier_organization[country_id]'] option[selected][value='840']"
    end

    test "address fields keep a 01-09 prefecture and label each field once" do
      org = create(:oroshi_supplier_organization)
      org.addresses.first.update!(subregion_id: 3)
      get edit_oroshi_supplier_organization_path(org)
      assert_select "select[name$='[subregion_id]'] option[selected][value='3']"
      assert_select "input[name$='[city]']", count: org.addresses.count
      assert_select "label[for$='_address2']"
      assert_select "select[data-subregions-url='#{oroshi_dashboard_subregions_path}']"
    end

    test "product variation form keeps a 01-09 prefecture and the saved country" do
      variation = create(:oroshi_product_variation, primary_content_subregion_id: 5)
      get edit_oroshi_product_variation_path(variation)
      assert_response :success
      assert_select "select[name='product_variation[primary_content_subregion_id]'] option[selected][value='5']"
      assert_select "select[name='product_variation[primary_content_country_id]'] option[selected][value='392']"
      assert_no_match(%r{</li>x}, response.body)
    end

    test "dashboard passes the subregions URL from the route helper" do
      get oroshi_root_path
      assert_response :success
      assert_select "[data-oroshi--dashboard-subregions-url-value='#{oroshi_dashboard_subregions_path}']"
    end

    # --- S7: preselect the open organization / supply type ------------------------------

    test "new supplier preselects the organization it was opened from" do
      create(:oroshi_supplier_organization)
      other = create(:oroshi_supplier_organization)
      get new_oroshi_supplier_organization_supplier_path(other)
      assert_response :success
      assert_select "select[name='supplier[supplier_organization_id]'] option[selected][value='#{other.id}']"
    end

    test "new supply type variation preselects the supply type it was opened from" do
      create(:oroshi_supply_type)
      other = create(:oroshi_supply_type)
      get new_oroshi_supply_type_supply_type_variation_path(other)
      assert_response :success
      assert_select "select[name='supply_type_variation[supply_type_id]'] option[selected][value='#{other.id}']"
    end

    # --- S8: 1-based positions ------------------------------------------------------------

    test "the top variation stays on top after a drag reorder and a later edit" do
      supply_type = create(:oroshi_supply_type)
      a, b, c = create_list(:oroshi_supply_type_variation, 3, supply_type: supply_type)
      # Payload as positionable_controller.js now sends it (1-based)
      patch update_positions_oroshi_supply_type_variations_path,
            params: { new_positions: [ { id: c.id, position: 1 }, { id: a.id, position: 2 }, { id: b.id, position: 3 } ] },
            as: :json
      assert_response :success

      patch oroshi_supply_type_variation_path(c), params: { autosave: true, oroshi_supply_type_variation: { name: "renamed" } }
      assert_equal [ c.id, a.id, b.id ], Oroshi::SupplyTypeVariation.where(supply_type: supply_type).order(:position).pluck(:id)
    end

    # --- M3: production zones keep their inactive state ----------------------------------

    test "editing an inactive production zone does not re-check active" do
      zone = create(:oroshi_production_zone, active: false)
      get edit_oroshi_production_zone_path(zone)
      assert_response :success
      assert_select "input[type=checkbox][name='production_zone[active]']:not([checked])"
    end

    # --- M4: product variation list -----------------------------------------------------

    test "product variations list toggles its own frame and adds to the open product" do
      variation = create(:oroshi_product_variation)
      get oroshi_product_product_variations_path(variation.product)
      assert_response :success
      assert_select "input[data-target='product_variations']"
      assert_select "a[href='#{new_oroshi_product_product_variation_path(variation.product)}']"
    end

    # --- M8: category index pages -------------------------------------------------------

    test "buyer categories index does not print the relation" do
      create(:oroshi_buyer_category)
      get oroshi_buyer_categories_path
      assert_response :success
      assert_no_match(/#&lt;ActiveRecord::Relation|#<ActiveRecord::Relation/, response.body)
    end

    test "order categories index does not print the relation" do
      create(:oroshi_order_category)
      get oroshi_order_categories_path
      assert_response :success
      assert_no_match(/#&lt;ActiveRecord::Relation|#<ActiveRecord::Relation/, response.body)
    end

    test "destroying a buyer category re-renders the list as a turbo stream" do
      category = create(:oroshi_buyer_category)
      delete oroshi_buyer_category_path(category), as: :turbo_stream
      assert_response :success
      assert_includes response.body, %(target="buyer_categories")
      assert_not Oroshi::BuyerCategory.exists?(category.id)
    end
  end
end
