# frozen_string_literal: true

require "application_system_test_case"

# Changing the country reloads the prefecture list from DashboardController#subregions.
# The URL comes from the route helper, so this works wherever the engine is mounted.
class OroshiSubregionSelectTest < ApplicationSystemTestCase
  include JavaScriptTest

  setup do
    @admin = create(:user, :admin)
    create(:onboarding_progress, :completed, user: @admin)
    login_as(@admin, scope: :user)
    @org = create(:oroshi_supplier_organization, subregion_id: 13)
  end

  test "changing the country reloads the prefecture list with integer values" do
    visit oroshi_root_path
    click_on I18n.t("oroshi.dashboard.index.suppliers_organizations")

    country = find("#supplier_organization_country_id", wait: 15)
    subregion = "#supplier_organization_subregion_id"
    assert_selector "#{subregion} option[value='1']", visible: :all, wait: 5

    country.find("option[value='840']").select_option # United States
    assert_selector "#{subregion} option[value='CA']", visible: :all, wait: 10
    assert_no_selector "#{subregion} option[value='1']", visible: :all

    country.find("option[value='392']").select_option
    assert_selector "#{subregion} option[value='1']", visible: :all, wait: 10
    assert_no_selector "#{subregion} option[value='01']", visible: :all
  end
end
