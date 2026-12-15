# frozen_string_literal: true

require "test_helper"

class Oroshi::ProductVariationTest < ActiveSupport::TestCase
  def setup
    @product_variation = create(:oroshi_product_variation) # Need create for production_zones
  end

  test "is valid with valid attributes" do
    assert @product_variation.valid?
  end

  # Validations
  # Skip validation tests that would break production_zones requirement
  test "is not valid without a name" do
    variation = create(:oroshi_product_variation)
    variation.name = nil
    assert_not variation.valid?
  end

  test "is not valid without a handle" do
    variation = create(:oroshi_product_variation)
    variation.handle = nil
    assert_not variation.valid?
  end

  test "is not valid without a primary_content_volume" do
    variation = create(:oroshi_product_variation)
    variation.primary_content_volume = nil
    assert_not variation.valid?
  end

  test "is not valid without a primary_content_country_id" do
    variation = create(:oroshi_product_variation)
    variation.primary_content_country_id = nil
    assert_not variation.valid?
  end

  test "region finds single-digit prefectures stored as integers" do
    variation = build(:oroshi_product_variation, primary_content_country_id: 392, primary_content_subregion_id: 1)
    assert_equal "JP", variation.country.code
    assert_equal "01", variation.region.code
  end

  test "is not valid without a primary_content_subregion_id" do
    variation = create(:oroshi_product_variation)
    variation.primary_content_subregion_id = nil
    assert_not variation.valid?
  end

  test "is not valid without active" do
    variation = create(:oroshi_product_variation)
    variation.active = nil
    assert_not variation.valid?
  end

  test "is not valid without production_zones" do
    variation = create(:oroshi_product_variation)
    variation.production_zones = []
    assert_not variation.valid?
  end

  # Product inventory is created on-demand by orders/production_requests, not automatically
  # So we're removing this test as it's testing incorrect behavior
  # describe 'creates a product inventory' do
  #   it 'after creation' do
  #     expect { create(:oroshi_product_variation) }.to change(Oroshi::ProductInventory, :count).by(1)
  #   end
  # end

  # Per box quantity
  test "find_per_box_quantity uses default_per_box only for the default receptacle" do
    default_receptacle = create(:oroshi_shipping_receptacle)
    other_receptacle = create(:oroshi_shipping_receptacle)
    variation = create(:oroshi_product_variation, default_shipping_receptacle: default_receptacle, default_per_box: 7)

    assert_equal 7, variation.find_per_box_quantity
    assert_equal 7, variation.find_per_box_quantity(default_receptacle)
    assert_equal other_receptacle.estimate_per_box_quantity(variation.product, adjustment: variation.spacing_volume_adjustment || 0.90),
                 variation.find_per_box_quantity(other_receptacle)
  end

  test "production_cost_estimate prices supply type unit materials without raising" do
    variation = create(:oroshi_product_variation, primary_content_volume: 2.0)
    variation.product.materials = [ create(:oroshi_material, per: "supply_type_unit", cost: 50) ]

    value, work = variation.production_cost_estimate(quantity: 3)

    assert_operator value, :>=, 50 * 2.0 * 3
    assert work["materials"].present?
  end
end
