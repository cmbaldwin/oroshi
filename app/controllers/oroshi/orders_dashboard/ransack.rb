# frozen_string_literal: true

module Oroshi
  module OrdersDashboard
    module Ransack
  extend ActiveSupport::Concern

  included do
    before_action :convert_date_params, only: %i[search]
    before_action :init_ransack_params, only: %i[search]
    helper_method :category_filter_ids
  end

  private

  def init_ransack_params
    params[:q] ||= {}
    params[:q][:shipping_date_gteq] ||= Time.zone.today
    params[:q][:shipping_date_lteq] ||= Time.zone.today
    form_select_options
  end

  def form_select_options
    @buyers = Oroshi::Buyer.active.order_by_associated_system_id
    @shipping_organizations = Oroshi::ShippingOrganization.active.order(:name)
    @shipping_methods = Oroshi::ShippingMethod.active
    @products = Oroshi::Product.by_product_variation_count
    @product_variations = Oroshi::ProductVariation.active
    @shipping_receptacles = Oroshi::ShippingReceptacle.active.order(:name, :handle, :cost)
    @order_categories = Oroshi::OrderCategory.all
    @buyer_categories = Oroshi::BuyerCategory.all
  end

  def convert_date_params
    return unless params[:q]

    %i[shipping_date_gteq shipping_date_lteq arrival_date_gteq arrival_date_lteq].each do |date_param|
      params[:q][date_param] = convert_date(params[:q][date_param]) if params[:q][date_param].present?
    end
  end

  # Order and buyer categories are many-to-many through join models that Ransack
  # can't traverse (their models don't expose ransackable attributes), so these two
  # filters are applied as plain subqueries before handing the rest to Ransack.
  CATEGORY_FILTERS = %w[order_category_id_in buyer_category_id_in].freeze

  def search_scope
    scope = policy_scope(Oroshi::Order).non_template
    order_category_ids = category_filter_ids("order_category_id_in")
    buyer_category_ids = category_filter_ids("buyer_category_id_in")
    if order_category_ids.any?
      scope = scope.where(id: Oroshi::Order::OrderCategory.where(order_category_id: order_category_ids)
                                                         .select(:order_id))
    end
    if buyer_category_ids.any?
      scope = scope.where(buyer_id: Oroshi::Buyer::BuyerCategory.where(buyer_category_id: buyer_category_ids)
                                                               .select(:buyer_id))
    end
    scope
  end

  def ransack_search_params
    params[:q].except(*CATEGORY_FILTERS)
  end

  def category_filter_ids(key)
    Array(params.dig(:q, key)).map(&:to_s).grep(/\A\d+\z/)
  end

  # The flatpickr inputs send ISO dates (2026-12-01); older links use 2026年12月01日.
  def convert_date(date_str)
    str = date_str.to_s.strip
    format = str.include?("\u5E74") ? "%Y\u5E74%m\u6708%d\u65E5" : "%Y-%m-%d"
    Date.strptime(str, format).iso8601
  rescue ArgumentError
    nil
  end
    end
  end
end
