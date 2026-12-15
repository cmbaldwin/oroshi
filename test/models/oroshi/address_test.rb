# frozen_string_literal: true

require "test_helper"

class Oroshi::AddressTest < ActiveSupport::TestCase
  test "subregion is found for prefectures 01-09 stored as integers" do
    address = build(:oroshi_address, country_id: 392, subregion_id: 1)
    assert_equal "01", address.subregion.code
    assert_equal Carmen::Country.coded("JP").subregions.coded("01").name, address.subregion.name

    address.subregion_id = 9
    assert_equal "09", address.subregion.code
  end

  test "invoice_line includes the prefecture for 01-09" do
    address = build(:oroshi_address, country_id: 392, subregion_id: 1, city: "札幌市", address1: "中央区1-1",
                                     address2: "")
    hokkaido = Carmen::Country.coded("JP").subregions.coded("01").name
    assert_equal "#{hokkaido}札幌市中央区1-1", address.invoice_line
  end

  test "subregion is nil without a country or subregion" do
    assert_nil build(:oroshi_address, country_id: nil, subregion_id: 1).subregion
    assert_nil build(:oroshi_address, country_id: 392, subregion_id: nil).subregion
  end

  test "option values are integers so they match the integer columns" do
    japan = Oroshi::Address.country_options.find { |_name, value| value == 392 }
    assert japan, "Japan should be listed with the integer value 392"

    options = Oroshi::Address.subregion_options(392)
    assert_equal 47, options.size
    assert_equal [ Carmen::Country.coded("JP").subregions.coded("01").name, 1 ], options.first
    assert(options.all? { |_name, value| value.is_a?(Integer) })
  end
end
