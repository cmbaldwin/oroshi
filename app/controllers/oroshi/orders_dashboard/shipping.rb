# frozen_string_literal: true

module Oroshi
  module OrdersDashboard
    module Shipping
  extend ActiveSupport::Concern

  included do
    # Callbacks
    before_action :set_shipping_orders, only: %i[shipping]
    before_action :filter_order_document_params, only: %i[shipping_chart shipping_list shipping_slips]
    before_action :set_shipping_document_vars, only: %i[shipping_chart shipping_list shipping_slips]
  end

  # GET /oroshi/orders/:date/shipping
  def shipping
    handle_dashboard_response("shipping") do
      @dashboard_csv_orders = shipping_csv_orders if request.format.csv?
    end
  end

  # GET /oroshi/orders/:date/shipping_chart(.:format)
  def shipping_chart
    send_shipping_document("shipping_chart")
  end

  # GET /oroshi/orders/:date/shipping_list(.:format)
  def shipping_list
    send_shipping_document("shipping_list")
  end

  # GET /oroshi/orders/:date/shipping_slips(.:format)
  def shipping_slips
    send_shipping_document("shipping_slips")
  end

  private

  def set_shipping_document_vars
    @shipping_organization = shipping_document_params[:shipping_organization_id]
    @print_empty_buyers = shipping_document_params[:print_empty_buyers]
  end

  def set_shipping_orders
    @orders = Oroshi::Order.non_template.where(shipping_date: @date)
                           .includes(:order_categories, :buyer, :product, :shipping_organization,
                                     shipping_method: %i[buyers],
                                     product_variation: %i[supply_type_variations product])
    set_filters
    @grouped_orders = @grouped_orders.group_by(&:shipping_organization)
    @products = Oroshi::Product.all.includes(%i[product_variations supply_type])
  end

  # The CSV button sits on one shipping organization's card: export that organization's
  # orders, narrowed by the active dashboard filters.
  def shipping_csv_orders
    organization_id = params[:shipping_organization_id].presence
    @grouped_orders.flat_map do |shipping_organization, orders|
      next [] if organization_id && shipping_organization&.id.to_s != organization_id.to_s

      orders
    end.uniq
  end

  def filter_order_document_params
    @order_document_options = {
      order_category_ids: shipping_document_params[:order_category_ids]&.reject(&:blank?),
      buyer_category_ids: shipping_document_params[:buyer_category_ids]&.reject(&:blank?),
      buyer_ids: shipping_document_params[:buyer_ids]&.reject(&:blank?),
      shipping_method_ids: shipping_document_params[:shipping_method_ids]&.reject(&:blank?)
    }.compact
  end

  def shipping_document_params
    params.permit(:print_empty_buyers, :shipping_organization_id, :paper, :button, :action, :date, :format,
                  order_category_ids: [], buyer_category_ids: [], buyer_ids: [], shipping_method_ids: [])
  end

  # Renders the PDF in-request and opens it in the browser (forms target a new tab).
  # These documents are small; the old Message/job hand-off had no UI to deliver the file.
  def send_shipping_document(document_type)
    pdf = Oroshi::Documents::OrderDocument.new(@date.to_s, document_type, @shipping_organization,
                                               @print_empty_buyers, @order_document_options.stringify_keys,
                                               paper: shipping_document_params[:paper])
    send_data pdf.render,
              filename: "#{@date}_#{t("oroshi.orders.documents.#{document_type}")}.pdf",
              type: "application/pdf",
              disposition: "inline"
  end
    end
  end
end
