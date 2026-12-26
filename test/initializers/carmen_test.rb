# frozen_string_literal: true

require "test_helper"

class CarmenLocaleTest < ActiveSupport::TestCase
  test "new threads resolve Japanese region names" do
    name = Thread.new { Carmen::Country.coded("JP").subregions.coded("28").name }.value
    assert_equal "兵庫県", name
  end
end
