# frozen_string_literal: true

require "test_helper"

# Hosts that turn off relative model naming post oroshi_order[...], not order[...].
class Oroshi::PrefixedParamsTest < ActionDispatch::IntegrationTest
  setup do
    sign_in create(:user, :admin)
  end

  test "an order posted with the prefixed key is saved" do
    order = create(:oroshi_order)
    new_date = order.shipping_date + 1

    patch oroshi.order_path(order), params: {
      oroshi_order: { shipping_date: new_date.strftime("%Y年%m月%d日"),
                      arrival_date: order.arrival_date.strftime("%Y年%m月%d日") }
    }

    assert_equal new_date, order.reload.shipping_date
  end
end
