# frozen_string_literal: true

require "test_helper"

class Oroshi::PaymentReceiptsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in create(:user, :admin)
    @buyer = create(:oroshi_buyer)
    @order1 = create(:oroshi_order, buyer: @buyer, shipping_date: Date.new(2026, 11, 1))
    @order2 = create(:oroshi_order, buyer: @buyer, shipping_date: Date.new(2026, 11, 2))
    @adjustment_type = create(:oroshi_payment_receipt_adjustment_type)
  end

  def receipt_params(overrides = {})
    { buyer_id: @buyer.id, deposit_date: "2026-12-01", issue_date: "2026-12-01", deadline_date: "2026-11-30",
      total: "10000", deposit_total: "0", note: "", order_ids: [ "", @order1.id.to_s, @order2.id.to_s ] }.merge(overrides)
  end

  # P1
  test "search accepts ISO dates from the date pickers" do
    old = create(:oroshi_payment_receipt, buyer: @buyer, deposit_date: Date.new(2026, 12, 1))
    get oroshi_payment_receipts_search_path, params: { q: { deposit_date_gteq: "2026-11-25", deposit_date_lteq: "2026-12-05" } }
    assert_response :success
    assert_select "##{ActionView::RecordIdentifier.dom_id(old)}"
  end

  test "search still accepts Japanese formatted dates" do
    old = create(:oroshi_payment_receipt, buyer: @buyer, deposit_date: Date.new(2026, 12, 1))
    get oroshi_payment_receipts_search_path,
        params: { q: { deposit_date_gteq: "2026年11月25日", deposit_date_lteq: "2026年12月05日" } }
    assert_select "##{ActionView::RecordIdentifier.dom_id(old)}"
  end

  test "search defaults to today when no dates are given" do
    create(:oroshi_payment_receipt, buyer: @buyer, deposit_date: Time.zone.today - 10)
    get oroshi_payment_receipts_search_path
    assert_response :success
    assert_select ".list-group-item[id^='oroshi_payment_receipt_']", count: 0
  end

  # P4 / create
  test "create links the selected orders, computes deposit total and confirms" do
    assert_difference "Oroshi::PaymentReceipt.count", 1 do
      post oroshi_payment_receipts_path, params: { payment_receipt: receipt_params(
        payment_receipt_adjustments_attributes: { "0" => { payment_receipt_adjustment_type_id: @adjustment_type.id, amount: "500" } }
      ) }
    end
    assert_response :success
    receipt = Oroshi::PaymentReceipt.unscoped.last
    assert_equal [ @order1.id, @order2.id ].sort, receipt.orders.pluck(:id).sort
    assert_equal 9500, receipt.deposit_total.to_i
    assert_select ".alert-success", text: /#{receipt.id}/
    # The re-rendered form keeps the linked orders selected, so a follow-up save doesn't drop them.
    assert_select "select[name='payment_receipt[order_ids][]'] option[selected][value='#{@order1.id}']"
  end

  test "create failure shows an error and works without a buyer" do
    post oroshi_payment_receipts_path, params: { payment_receipt: receipt_params(buyer_id: "", order_ids: [ "" ]) }
    assert_response :unprocessable_entity
    assert_select ".alert-danger"
  end

  test "update keeps orders that are still selected" do
    receipt = create(:oroshi_payment_receipt, buyer: @buyer)
    Oroshi::Order.where(id: [ @order1.id, @order2.id ]).update_all(payment_receipt_id: receipt.id)

    patch oroshi_payment_receipt_path(receipt), params: { payment_receipt: receipt_params(total: "12000") }
    assert_response :success
    assert_equal 12_000, receipt.reload.total.to_i
    assert_equal [ @order1.id, @order2.id ].sort, receipt.orders.pluck(:id).sort
    assert_select ".alert-success"
  end

  test "update replaces the order selection and ignores other buyers' orders" do
    other_order = create(:oroshi_order, buyer: create(:oroshi_buyer))
    receipt = create(:oroshi_payment_receipt, buyer: @buyer)
    @order1.update_column(:payment_receipt_id, receipt.id)

    patch oroshi_payment_receipt_path(receipt),
          params: { payment_receipt: receipt_params(order_ids: [ "", @order2.id.to_s, other_order.id.to_s ]) }
    assert_equal [ @order2.id ], receipt.orders.pluck(:id)
    assert_nil @order1.reload.payment_receipt_id
    assert_nil other_order.reload.payment_receipt_id
  end

  test "update failure returns 422 without unlinking orders" do
    receipt = create(:oroshi_payment_receipt, buyer: @buyer)
    @order1.update_column(:payment_receipt_id, receipt.id)
    patch oroshi_payment_receipt_path(receipt), params: { payment_receipt: receipt_params(total: "0", order_ids: [ "" ]) }
    assert_response :unprocessable_entity
    assert_equal receipt.id, @order1.reload.payment_receipt_id
  end

  test "update removes a zero-amount saved adjustment" do
    receipt = create(:oroshi_payment_receipt, buyer: @buyer, total: 1000, deposit_total: 900)
    adjustment = receipt.payment_receipt_adjustments.create!(payment_receipt_adjustment_type: @adjustment_type, amount: 100)
    patch oroshi_payment_receipt_path(receipt), params: { payment_receipt: receipt_params(
      total: "1000", payment_receipt_adjustments_attributes: { "0" => { id: adjustment.id, amount: "0",
                                                                       payment_receipt_adjustment_type_id: @adjustment_type.id } }
    ) }
    assert_response :success
    assert_not Oroshi::PaymentReceiptAdjustment.exists?(adjustment.id)
    assert_equal 1000, receipt.reload.deposit_total.to_i
  end

  # P5
  test "edit renders the form with delete button" do
    receipt = create(:oroshi_payment_receipt, buyer: @buyer)
    get edit_oroshi_payment_receipt_path(receipt, q: { deposit_date_gteq: "2026-12-01" })
    assert_response :success
    assert_select "form[action='#{oroshi_payment_receipt_path(receipt)}']"
    assert_select "form[data-turbo-confirm] input[name='_method'][value='delete']"
  end

  test "search results link to edit and delete" do
    receipt = create(:oroshi_payment_receipt, buyer: @buyer)
    get oroshi_payment_receipts_search_path
    assert_select "a[href^='#{edit_oroshi_payment_receipt_path(receipt)}']"
    assert_select "form[action='#{oroshi_payment_receipt_path(receipt)}'][data-turbo-confirm]"
  end

  test "destroy releases orders and returns to the search" do
    receipt = create(:oroshi_payment_receipt, buyer: @buyer)
    @order1.update_column(:payment_receipt_id, receipt.id)
    q = { deposit_date_gteq: "2026-12-01", deposit_date_lteq: "2026-12-31" }

    assert_difference "Oroshi::PaymentReceipt.count", -1 do
      delete oroshi_payment_receipt_path(receipt), params: { q: q }
    end
    assert_redirected_to oroshi_payment_receipts_search_path(q: q)
    assert_nil @order1.reload.payment_receipt_id
  end

  test "destroy without search params returns to the payments page" do
    receipt = create(:oroshi_payment_receipt, buyer: @buyer)
    delete oroshi_payment_receipt_path(receipt)
    assert_redirected_to oroshi_payment_receipts_path
  end

  # P11
  test "order templates are not outstanding payments" do
    create(:oroshi_order_template, order: @order2)
    assert_equal [ @order1.id ], @buyer.outstanding_payment_orders.pluck(:id)

    template_only_buyer = create(:oroshi_buyer)
    create(:oroshi_order_template, order: create(:oroshi_order, buyer: template_only_buyer))
    get oroshi_payment_receipts_quick_entry_path
    assert_response :success
    assert_select "a[href='#{oroshi_payment_receipts_buyer_outstanding_path(template_only_buyer)}']", count: 0
    assert_select "a[href='#{oroshi_payment_receipts_buyer_outstanding_path(@buyer)}']"
  end

  test "manual entry passes the outstanding orders URL from the route helper" do
    get oroshi_payment_receipts_single_entry_path
    assert_response :success
    assert_select "[data-oroshi--payment-receipts--dashboard-outstanding-orders-url-value='#{outstanding_payment_orders_oroshi_buyer_path('__BUYER_ID__')}']"
  end

  test "inactive adjustment types are not offered" do
    create(:oroshi_payment_receipt_adjustment_type, name: "停止中", active: false)
    get oroshi_payment_receipts_buyer_outstanding_path(@buyer)
    assert_response :success
    assert_no_match "停止中", response.body
  end
end
