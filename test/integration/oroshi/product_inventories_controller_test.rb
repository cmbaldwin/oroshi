# frozen_string_literal: true

require "test_helper"

# Regression: the production dashboard (製造日表 / 出荷日表) date boxes link to
# product_inventories#new / #show. The controller listed a non-existent :destroy
# action in a before_action :only, which raises AbstractController::ActionNotFound
# on every action once raise_on_missing_callback_actions is enabled.
class Oroshi::ProductInventoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in create(:user, :admin)
    @inventory = create(:oroshi_product_inventory)
    @variation = @inventory.product_variation
  end

  test "callbacks only reference actions the controller defines" do
    controller = Oroshi::ProductInventoriesController
    controller._process_action_callbacks.each do |callback|
      filter = callback.instance_variable_get(:@if).grep(AbstractController::Callbacks::ActionFilter).first
      next unless filter

      missing = filter.instance_variable_get(:@actions).to_a.reject { |a| controller.action_methods.include?(a.to_s) }
      assert_empty missing, "#{callback.filter} lists undefined actions"
    end
  end

  test "new renders for a dashboard date box" do
    date = Time.zone.today
    get new_oroshi_product_inventory_path(product_variation: @variation.id, manufacture_date: date,
                                          expiration_date: date + 3.days)
    assert_response :success
  end

  test "show renders an existing inventory" do
    get oroshi_product_inventory_path(@inventory)
    assert_response :success
  end
end
