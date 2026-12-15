# frozen_string_literal: true

require "test_helper"

class Oroshi::ProductTest < ActiveSupport::TestCase
  def setup
    @product = build(:oroshi_product)
  end

  test "is valid with valid attributes" do
    assert @product.valid?
  end

  # Validations
  test "is not valid without a name" do
    @product.name = nil
    assert_not @product.valid?
  end

  test "is not valid without units" do
    @product.units = nil
    assert_not @product.valid?
  end

  test "is not valid without active" do
    @product.active = nil
    assert_not @product.valid?
  end

  # Material cost
  test "material priced per supply type unit uses the variation's content volume" do
    product = create(:oroshi_product)
    material = create(:oroshi_material, per: "supply_type_unit", cost: 200)
    product.materials = [ material ]
    receptacle = create(:oroshi_shipping_receptacle)
    variation = create(:oroshi_product_variation, product: product, default_shipping_receptacle: receptacle,
                                                  primary_content_volume: 0.5)

    cost = product.material_cost(receptacle, item_quantity: 10, receptacle_quantity: 1, product_variation: variation)

    assert_in_delta 200 * 0.5 * 10, cost
  end

  test "material priced per supply type unit adds nothing without a variation instead of raising" do
    product = create(:oroshi_product)
    product.materials = [ create(:oroshi_material, per: "supply_type_unit", cost: 200) ]

    assert_in_delta 0, product.material_cost(create(:oroshi_shipping_receptacle), item_quantity: 10, receptacle_quantity: 1)
  end
end
