# frozen_string_literal: true

require "test_helper"

class RecordingDataTest < ActiveSupport::TestCase
  test "prices do not depend on the language of the handles" do
    salmon = create(:oroshi_product_variation, handle: "鮭フィレ1kg")
    create(:oroshi_product_variation, handle: "salmon-fillet-500g")
    create(:oroshi_buyer).shipping_methods << create(:oroshi_shipping_method)

    capture_io { load Oroshi::Engine.root.join("docs/guide/tools/seeds/recording_data.rb") }

    prices = Oroshi::Order.where(product_variation: salmon).pluck(:sale_price_per_item)
    assert prices.any?
    assert prices.all? { |price| price.between?(2360, 2440) }, prices.inspect
  end
end
