# frozen_string_literal: true

require "test_helper"

class Oroshi::DashboardDocumentsTest < ActionDispatch::IntegrationTest
  include PdfAssertions

  setup do
    sign_in create(:user, :admin)
    @date = Time.zone.today
    @order = create(:oroshi_order, shipping_date: @date)
  end

  def fetch(type, **params)
    get oroshi_orders_order_dashboard_document_path(@date, type, format: :pdf), params: params
    assert_response :success
    assert_equal "application/pdf", response.media_type
    response.body
  end

  {
    "supply_volumes" => %i[a4 portrait],
    "production_manufacture" => %i[b4 landscape],
    "production_shipping" => %i[b4 landscape],
    "production_requests" => %i[a4 portrait],
    "production_inventory" => %i[a4 portrait],
    "sales" => %i[a4 portrait],
    "revenue" => %i[a4 landscape]
  }.each do |type, (paper, orientation)|
    test "#{type} defaults to #{paper} #{orientation} and honours the paper choice" do
      assert_pdf_paper fetch(type), paper, orientation
      other = paper == :a4 ? :b4 : :a4
      assert_pdf_paper fetch(type, paper: other.to_s), other, orientation
    end
  end

  test "revenue accepts dashboard filters" do
    assert_pdf fetch("revenue", buyer_ids: [ @order.buyer_id.to_s ])
  end

  test "unknown document types are not found" do
    get oroshi_orders_order_dashboard_document_path(@date, "nope", format: :pdf)
    assert_response :not_found
  end
end
