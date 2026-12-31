# frozen_string_literal: true

require "test_helper"

module Oroshi
  class OrderEntryTest < ActionDispatch::IntegrationTest
    setup do
      sign_in create(:user, :admin)
      @date = Time.zone.today
    end

    test "new order entry page is a full page form and keeps the dated modal route" do
      get oroshi_new_order_entry_path(date: @date)

      assert_response :success
      assert_select "form[action=?]", oroshi_orders_path
      assert_select "select[name='order[buyer_id]']"
      assert_select "[data-controller~='oroshi--orders--order-form'][data-oroshi--orders--order-form-estimate-url-value]"
      assert_select "input[type='hidden'][name='return_to'][value='page']"
      assert_select "a[href=?]", oroshi_orders_path(date: @date)

      get oroshi_new_order_path(date: @date), as: :turbo_stream

      assert_response :success
      assert_match "orders_modal_content", response.body
    end

    test "standalone edit renders the full form while the row frame keeps the inline quantity row" do
      order = create(:oroshi_order)

      get oroshi_edit_order_path(order)

      assert_response :success
      assert_select "form[action=?]", oroshi_order_path(order)
      # The form works out costs from the chosen buyer's option.
      assert_select "select[name='order[buyer_id]'] option[selected][value='#{order.buyer_id}'][data-handling-cost][data-optional-cost]"
      assert_select "input[type='hidden'][name='return_to'][value='page']"

      get oroshi_edit_order_path(order), headers: frame(order)

      assert_response :success
      assert_select "form[action=?]", oroshi_quantity_update_order_path(order)
      assert_select "input[name='order[receptacle_quantity]']"
      assert_select "a[href=?][data-turbo-frame='_top']", oroshi_edit_order_path(order)
    end

    test "full page create and update return to the order dashboard" do
      assert_difference("Oroshi::Order.count", 1) do
        post oroshi_orders_path, params: { order: order_attributes, return_to: "page" }
      end
      order = Oroshi::Order.order(:id).last
      assert_redirected_to oroshi_orders_path(date: order.shipping_date)
      assert_equal I18n.t("oroshi.order_entry.created"), flash[:notice]

      new_date = @date + 1
      patch oroshi_order_path(order), params: {
        order: { shipping_date: japanese_date(new_date), arrival_date: japanese_date(order.arrival_date) },
        return_to: "page"
      }
      assert_response :see_other
      assert_redirected_to oroshi_orders_path(date: new_date)
      assert_equal new_date, order.reload.shipping_date
      assert_equal I18n.t("oroshi.order_entry.updated"), flash[:notice]
    end

    test "copying a template from the full page redirects" do
      order = create(:oroshi_order)

      patch oroshi_order_path(order), params: {
        order: { copy_template: "1" }.merge(
          %i[shipping_date arrival_date manufacture_date expiration_date].index_with { japanese_date(order.public_send(_1)) }
        ),
        return_to: "page"
      }

      assert_redirected_to oroshi_orders_path(date: order.shipping_date)
      assert_equal I18n.t("oroshi.order_entry.template_created"), flash[:notice]
    end

    test "invalid full page create and update re-render the form with errors" do
      assert_no_difference("Oroshi::Order.count") do
        post oroshi_orders_path, params: { order: order_attributes.merge(shipping_date: nil), return_to: "page" }
      end

      assert_response :unprocessable_entity
      assert_select ".alert-danger"
      assert_select "form[action=?]", oroshi_orders_path

      order = create(:oroshi_order)
      patch oroshi_order_path(order), params: { order: { shipping_date: "" }, return_to: "page" }

      assert_response :unprocessable_entity
      assert_select "form[action=?]", oroshi_order_path(order)
    end

    test "vip can use the full page" do
      sign_in create(:user, :vip)

      get oroshi_new_order_entry_path

      assert_response :success
    end

    test "employee cannot open or submit the full page but keeps the read-only row" do
      order = create(:oroshi_order)
      sign_in create(:user, :employee)

      get oroshi_new_order_entry_path
      assert_response :see_other

      get oroshi_edit_order_path(order)
      assert_response :success
      assert_select "input[name='order[buyer_id]'], select[name='order[buyer_id]']", count: 0

      assert_no_difference("Oroshi::Order.count") do
        post oroshi_orders_path, params: { order: order_attributes, return_to: "page" }
      end
      assert_response :see_other

      get oroshi_edit_order_path(order), headers: frame(order)
      assert_response :success
      assert_select "a[href=?]", oroshi_edit_order_path(order), count: 0

      get oroshi_orders_path(date: @date)
      assert_response :success
      assert_select "a[href=?]", oroshi_new_order_entry_path(date: @date), count: 0
    end

    test "supplier and user cannot open the full page" do
      %i[supplier user].each do |role|
        sign_in create(:user, role)
        get oroshi_new_order_entry_path
        assert_response :see_other, role.to_s
      end
    end

    private

    def frame(order)
      { "Turbo-Frame" => ActionView::RecordIdentifier.dom_id(order) }
    end

    def japanese_date(date)
      date.strftime("%Y\u5E74%m\u6708%d\u65E5")
    end

    def order_attributes
      product_variation = create(:oroshi_product_variation)

      {
        buyer_id: create(:oroshi_buyer).id,
        product_variation_id: product_variation.id,
        shipping_receptacle_id: product_variation.default_shipping_receptacle.id,
        shipping_method_id: create(:oroshi_shipping_method).id,
        item_quantity: 20,
        receptacle_quantity: 1,
        freight_quantity: 1,
        sale_price_per_item: 100,
        adjustment: 100,
        is_order_template: "0",
        shipping_date: japanese_date(@date),
        arrival_date: japanese_date(@date + 1),
        manufacture_date: japanese_date(@date - 1),
        expiration_date: japanese_date(@date + 30)
      }
    end
  end
end
