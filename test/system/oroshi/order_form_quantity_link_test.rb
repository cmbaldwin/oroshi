# frozen_string_literal: true

require "application_system_test_case"

# New-order modal: the per-box estimate is fetched from an engine route passed in by Rails,
# and item / box / freight quantities stay linked.
class OroshiOrderFormQuantityLinkTest < ApplicationSystemTestCase
  include JavaScriptTest

  setup do
    @admin = create(:user, :admin)
    create(:onboarding_progress, :completed, user: @admin)
    login_as(@admin, scope: :user)
    @date = Time.zone.today

    @receptacle = create(:oroshi_shipping_receptacle, default_freight_bundle_quantity: 4)
    @product = create(:oroshi_product)
    @variation = create(:oroshi_product_variation, product: @product, default_shipping_receptacle: @receptacle,
                                                   default_per_box: 10)
    @buyer = create(:oroshi_buyer)
    create(:oroshi_shipping_method, buyers: [ @buyer ])
  end

  test "box quantity recalculates item and freight quantities" do
    visit oroshi_orders_path(date: @date)
    find("a[href='#{oroshi_new_order_path(date: @date)}']", wait: 15).click

    within "#orders_modal_content" do
      find("#order_buyer_id", wait: 10).find("option[value='#{@buyer.id}']").select_option
      find("#product").find("option[value='#{@product.id}']").select_option
      find("#order_product_variation_id").find("option[value='#{@variation.id}']").select_option

      estimate = "[data-oroshi--orders--order-form-target='shippingReceptacleEstimatePerBoxQuantity']"
      assert_selector estimate, text: "10", wait: 10

      box = find("#order_receptacle_quantity")
      box.fill_in with: "3"
      box.send_keys(:tab)

      assert_equal "30", find("#order_item_quantity").value
      assert_equal "1", find("#order_freight_quantity").value
    end
  end
end
