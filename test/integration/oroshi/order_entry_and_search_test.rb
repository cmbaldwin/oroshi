# frozen_string_literal: true

require "test_helper"

# Order entry (注文表), order templates and order search behavior.
class Oroshi::OrderEntryAndSearchTest < ActionDispatch::IntegrationTest
  setup do
    @admin = create(:user, :admin)
    sign_in @admin
    @today = Time.zone.today
  end

  # --- Order search -------------------------------------------------------

  test "search accepts ISO dates from the flatpickr inputs" do
    order = create(:oroshi_order, shipping_date: @today + 5.days, arrival_date: @today + 6.days)
    day = (@today + 5.days).iso8601
    get oroshi_search_orders_path, params: { q: { shipping_date_gteq: day, shipping_date_lteq: day } }
    assert_response :success
    assert_select "input[name='q[shipping_date_gteq]'][value='#{day}']"
    assert_includes order_ids_in_results, order.id
  end

  test "search still accepts Japanese formatted dates" do
    order = create(:oroshi_order, shipping_date: @today + 3.days, arrival_date: @today + 4.days)
    day = (@today + 3.days).strftime("%Y年%m月%d日")
    get oroshi_search_orders_path, params: { q: { shipping_date_gteq: day, shipping_date_lteq: day } }
    assert_response :success
    assert_includes order_ids_in_results, order.id
  end

  test "search filters by order category and keeps the selection" do
    category = create(:oroshi_order_category)
    in_category = create(:oroshi_order)
    in_category.order_categories << category
    other = create(:oroshi_order)

    get oroshi_search_orders_path, params: search_today(order_category_id_in: [ "", category.id.to_s ])
    assert_response :success
    ids = order_ids_in_results
    assert_includes ids, in_category.id
    assert_not_includes ids, other.id
    assert_select "select#q_order_category_id_in option[selected][value='#{category.id}']"
  end

  test "search filters by buyer category" do
    category = create(:oroshi_buyer_category)
    categorized_buyer = create(:oroshi_buyer)
    categorized_buyer.buyer_categories << category
    in_category = create(:oroshi_order, buyer: categorized_buyer)
    other = create(:oroshi_order, buyer: create(:oroshi_buyer))

    get oroshi_search_orders_path, params: search_today(buyer_category_id_in: [ category.id.to_s ])
    ids = order_ids_in_results
    assert_includes ids, in_category.id
    assert_not_includes ids, other.id
    assert_select "select#q_buyer_category_id_in option[selected][value='#{category.id}']"
  end

  test "search keeps ransack select filters selected" do
    order = create(:oroshi_order)
    get oroshi_search_orders_path, params: search_today(buyer_id_in: [ order.buyer_id.to_s ],
                                                        product_variation_id_in: [ order.product_variation_id.to_s ])
    assert_select "select#q_buyer_id_in option[selected][value='#{order.buyer_id}']"
    assert_select "select#q_product_variation_id_in option[selected][value='#{order.product_variation_id}']"
  end

  test "search excludes order templates" do
    order = create(:oroshi_order)
    template = create(:oroshi_order_template)
    get oroshi_search_orders_path, params: search_today
    ids = order_ids_in_results
    assert_includes ids, order.id
    assert_not_includes ids, template.order_id
  end

  # --- 注文表 rows --------------------------------------------------------------

  test "quantity_update with a zero quantity returns a validation message instead of a 500" do
    order = create(:oroshi_order)
    patch oroshi_quantity_update_order_path(order),
          params: { order: { item_quantity: 0, receptacle_quantity: 1, freight_quantity: 1 } }
    assert_response :unprocessable_entity
    assert_equal [ I18n.t("oroshi.orders.messages.quantity_cannot_be_zero") ], response.parsed_body["errors"]
    assert_equal 20, order.reload.item_quantity
  end

  test "employees see a read-only order row" do
    order = create(:oroshi_order)
    sign_in create(:user, :employee)
    get edit_oroshi_order_path(order)
    assert_response :success
    assert_select "input[name='order[item_quantity]'][disabled]"
    assert_select "turbo-frame#order_#{order.id} button[type='submit']", count: 0
  end

  test "employees cannot update quantities or prices" do
    order = create(:oroshi_order)
    employee = create(:user, :employee)
    sign_in employee
    patch oroshi_quantity_update_order_path(order),
          params: { order: { item_quantity: 50, receptacle_quantity: 3, freight_quantity: 1 } }
    assert_includes [ 303, 403 ], response.status, "expected the quantity update to be denied"
    sign_in employee # the denied request never stored the session cookie
    patch oroshi_price_update_order_path(order), params: { order: { sale_price_per_item: 9999 } }
    assert_includes [ 303, 403 ], response.status, "expected the price update to be denied"
    assert_not_equal 50, order.reload.item_quantity
    assert_not_equal 9999, order.sale_price_per_item.to_i
  end

  test "employees can open the dashboard tabs" do
    sign_in create(:user, :employee)
    get oroshi_orders_orders_path(@today)
    assert_response :success
  end

  test "suppliers cannot open the dashboard tabs" do
    sign_in create(:user, :supplier)
    get oroshi_orders_orders_path(@today)
    assert_includes [ 303, 403 ], response.status, "expected suppliers to be kept out of the order tabs"
  end

  # --- Templates ----------------------------------------------------------------

  test "destroy_template removes the template's frame" do
    template = create(:oroshi_order_template)
    delete oroshi_delete_template_path(template)
    assert_includes response.body, %(target="order_template_#{template.id}")
  end

  test "new_order_from_template replaces the template's frame" do
    template = create(:oroshi_order_template)
    assert_difference("Oroshi::Order.count", 1) do
      post oroshi_new_order_from_template_path(template), as: :turbo_stream,
           params: { oroshi_order: { shipping_date: @today.iso8601, item_quantity: 20, receptacle_quantity: 1,
                                     freight_quantity: 1 } }
    end
    assert_includes response.body, %(target="order_template_#{template.id}")
  end

  test "new_order_from_template failure re-renders the template row with errors" do
    template = create(:oroshi_order_template)
    assert_no_difference("Oroshi::Order.count") do
      post oroshi_new_order_from_template_path(template), as: :turbo_stream,
           params: { oroshi_order: { shipping_date: "", item_quantity: 20, receptacle_quantity: 1,
                                     freight_quantity: 1 } }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, %(target="order_template_#{template.id}")
    assert_includes response.body, "alert-danger"
  end

  test "copying a template puts the categories on the copy, not the original" do
    original_category = create(:oroshi_order_category)
    new_category = create(:oroshi_order_category)
    template = create(:oroshi_order_template)
    original = template.order
    original.order_categories << original_category

    assert_difference("Oroshi::OrderTemplate.count", 1) do
      patch oroshi_order_path(original), params: {
        order: { copy_template: "1", is_order_template: "1", order_category_ids: [ "", new_category.id.to_s ],
                 shipping_date: original.shipping_date.iso8601, arrival_date: original.arrival_date.iso8601,
                 manufacture_date: original.manufacture_date.iso8601,
                 expiration_date: original.expiration_date.iso8601 }
      }
    end
    assert_equal [ original_category ], original.reload.order_categories.to_a
    copy = Oroshi::OrderTemplate.where.not(id: template.id).last.order
    assert_equal [ new_category ], copy.order_categories.to_a
  end

  test "order modal title reflects editing" do
    order = create(:oroshi_order)
    get oroshi_order_show_path(order), as: :turbo_stream
    assert_includes response.body, I18n.t("oroshi.orders.modal.edit_order_title")
  end

  test "new order modal passes endpoint URLs from the engine routes" do
    get oroshi_new_order_path(@today), as: :turbo_stream
    assert_response :success
    body = CGI.unescapeHTML(response.body)
    assert_includes body, I18n.t("oroshi.orders.modal.new_order_title")
    assert_includes body, "/shipping_receptacles/__shipping_receptacle_id__/estimate_per_box_quantity/__product_variation_id__"
    assert_includes body, "/products/__product_id__/material_cost/__shipping_receptacle_id__/__item_quantity__/" \
                          "__receptacle_quantity__/__freight_quantity__"
    assert_includes body, "/buyers/__buyer_id__/orders/__date__"
  end

  private

  def search_today(extra = {})
    { q: { shipping_date_gteq: @today.iso8601, shipping_date_lteq: @today.iso8601 }.merge(extra) }
  end

  def order_ids_in_results
    controller.instance_variable_get(:@orders).values.flatten.map(&:id)
  end
end
