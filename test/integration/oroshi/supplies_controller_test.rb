# frozen_string_literal: true

require "test_helper"

class Oroshi::SuppliesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = create(:user, :admin)
    sign_in @admin
  end

  # GET #index
  test "GET index returns http success" do
    get oroshi_supplies_path
    assert_response :success
  end

  # PATCH #update
  test "PATCH update returns http success" do
    supply = create(:oroshi_supply)
    updated_attributes = attributes_for(:oroshi_supply, quantity: 10)
    patch oroshi_supply_path(supply), params: { oroshi_supply: updated_attributes }
    assert_response :success
  end

  # Regression: the entry form posts params under `supply`, not `oroshi_supply`.
  test "PATCH update accepts the form param key" do
    supply = create(:oroshi_supply)
    patch oroshi_supply_path(supply), params: { supply: { quantity: 12 } }
    assert_response :success
    assert_equal 12, supply.reload.quantity
  end
end
