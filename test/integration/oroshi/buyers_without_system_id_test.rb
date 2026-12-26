# frozen_string_literal: true

require "test_helper"

# The system ID is optional. A day with one buyer that has it and one that does not used to crash.
class Oroshi::BuyersWithoutSystemIdTest < ActionDispatch::IntegrationTest
  test "orders and shipping tabs open when only some buyers have a system ID" do
    sign_in create(:user, :admin)
    first = create(:oroshi_order, shipping_date: Time.zone.today, arrival_date: Time.zone.tomorrow)
    second = first.dup.tap { |order| order.buyer = create(:oroshi_buyer) }
    second.buyer.shipping_methods << first.shipping_method
    second.save!
    first.buyer.update_columns(associated_system_id: "12")
    second.buyer.update_columns(associated_system_id: nil)

    get oroshi_orders_orders_path(date: Time.zone.today)
    assert_response :success
    assert_select "turbo-frame#order_#{first.id}" # the rows load later in their own frames
    assert_select "turbo-frame#order_#{second.id}"

    get oroshi_orders_shipping_path(date: Time.zone.today)
    assert_response :success
    assert_select "table", text: /#{Regexp.escape(first.buyer.handle)}/
    assert_select "table", text: /#{Regexp.escape(second.buyer.handle)}/
  end
end
