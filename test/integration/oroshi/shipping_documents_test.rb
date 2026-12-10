# frozen_string_literal: true

require "test_helper"

class Oroshi::ShippingDocumentsTest < ActionDispatch::IntegrationTest
  include PdfAssertions

  setup do
    sign_in create(:user, :admin)
    @date = Time.zone.today
    @order = create(:oroshi_order, shipping_date: @date)
  end

  def fetch(route, **params)
    get send("oroshi_orders_order_#{route}_path", date: @date, format: :pdf),
        params: { shipping_organization_id: @order.shipping_organization.id, **params }
    assert_response :success
    assert_equal "application/pdf", response.media_type
    response.body
  end

  test "shipping chart defaults to B4 landscape" do
    assert_pdf_paper fetch(:shipping_chart), :b4, :landscape
  end

  test "shipping list honours the paper choice" do
    assert_pdf_paper fetch(:shipping_list, paper: "a4"), :a4, :landscape
  end

  test "shipping slips default to A4 portrait and accept B4" do
    assert_pdf_paper fetch(:shipping_slips), :a4, :portrait
    assert_pdf_paper fetch(:shipping_slips, paper: "b4"), :b4, :portrait
  end
end
