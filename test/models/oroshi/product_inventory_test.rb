# frozen_string_literal: true

require "test_helper"

class Oroshi::ProductInventoryTest < ActiveSupport::TestCase
  def setup
    @product_inventory = build(:oroshi_product_inventory)
  end

  test "is valid with valid attributes" do
    assert @product_inventory.valid?
  end

  # Validations
  test "is not valid without a quantity" do
    @product_inventory.quantity = nil
    assert_not @product_inventory.valid?
  end

  # Is updated by product requests and orders
  test "updates the product inventory quantity after production request update" do
    product_variation = create(:oroshi_product_variation)
    product_inventory = create(:oroshi_product_inventory, product_variation: product_variation, quantity: 0)
    production_request = create(:oroshi_production_request,
                                fulfilled_quantity: 0,
                                product_variation: product_variation,
                                product_inventory: product_inventory)

    # Test production requests increase inventory
    production_request.update(status: :completed, fulfilled_quantity: 5)
    assert_equal 5, product_inventory.reload.quantity

    production_request.update(status: :completed, fulfilled_quantity: 10)
    assert_equal 10, product_inventory.reload.quantity

    # Test orders decrease inventory when shipped
    buyer = create(:oroshi_buyer)
    shipping_method = buyer.shipping_methods.first
    order = create(:oroshi_order,
                   product_variation: product_variation,
                   product_inventory: product_inventory,
                   status: :confirmed,
                   shipping_method: shipping_method,
                   item_quantity: 5,
                   buyer: buyer)
    order.update(status: :shipped)
    assert_equal 5, product_inventory.reload.quantity # 10 - 5
  end

  # Converting outstanding orders to production requests
  test "convert requests only what orders need beyond stock and open requests" do
    inventory = create(:oroshi_product_inventory, quantity: 5)
    create(:oroshi_order, product_variation: inventory.product_variation, item_quantity: 20, status: :confirmed,
                          manufacture_date: inventory.manufacture_date, expiration_date: inventory.expiration_date)
    inventory.reload
    inventory.update_column(:quantity, 5)

    inventory.convert_outstanding_orders_to_requests

    assert_equal [ 15 ], inventory.production_requests.reload.map(&:request_quantity)

    # Already requested: converting again adds nothing
    assert_no_difference -> { inventory.production_requests.count } do
      inventory.reload.convert_outstanding_orders_to_requests
    end
  end

  test "convert never creates a negative request when stock covers the orders" do
    inventory = create(:oroshi_product_inventory, quantity: 100)
    create(:oroshi_order, product_variation: inventory.product_variation, item_quantity: 20, status: :confirmed,
                          manufacture_date: inventory.manufacture_date, expiration_date: inventory.expiration_date)
    inventory.reload.update_column(:quantity, 100)

    assert_no_difference -> { Oroshi::ProductionRequest.count } do
      inventory.convert_outstanding_orders_to_requests
    end
  end

  test "to_s does not raise without an expiration date" do
    inventory = Oroshi::ProductInventory.new(manufacture_date: Date.new(2026, 12, 1))

    assert_equal "12月01日", inventory.to_s
  end
end
