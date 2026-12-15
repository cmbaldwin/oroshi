# frozen_string_literal: true

module Oroshi
  module PaymentReceiptsDashboard
    module Ransack
      extend ActiveSupport::Concern

      included do
        before_action :convert_date_params, only: %i[search]
        before_action :init_ransack_params, only: %i[search]
      end

      private

      def init_ransack_params
        params[:q] ||= {}
        today = Time.zone.today.iso8601
        params[:q][:deposit_date_gteq] ||= today
        params[:q][:deposit_date_lteq] ||= today
        form_select_options
      end

      def form_select_options
        @buyers = Oroshi::Buyer.active.order_by_associated_system_id
        @buyer_categories = Oroshi::BuyerCategory.all
      end

      def convert_date_params
        return unless params[:q]

        %i[deposit_date_gteq deposit_date_lteq].each do |date_param|
          params[:q][date_param] = convert_date(params[:q][date_param]) if params[:q][date_param].present?
        end
      end

      # The date pickers post ISO dates (2026-12-01); older links used 2026年12月01日.
      def convert_date(date_str)
        date_str = date_str.to_s.strip
        date = if date_str.match?(/\A\d{4}年/)
                 Date.strptime(date_str, "%Y年%m月%d日")
        else
                 Date.iso8601(date_str)
        end
        date.iso8601
      rescue ArgumentError
        nil
      end
    end
  end
end
