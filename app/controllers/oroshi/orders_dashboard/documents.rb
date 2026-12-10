# frozen_string_literal: true

module Oroshi
  module OrdersDashboard
    # Typst PDF / CSV exports of the 供給量, 製造表, 単価記載 and 収入・計算 tabs.
    module Documents
  extend ActiveSupport::Concern

  # GET /oroshi/orders/:date/documents/:document_type(.pdf|.csv)
  def dashboard_document
    return head :not_found unless Oroshi::Documents::Dashboard::TYPES.key?(params[:document_type])

    document = Oroshi::Documents::Dashboard.for(params[:document_type], @date,
                                                paper: params[:paper], options: dashboard_document_filters)
    if request.format.csv?
      send_data document.to_csv, filename: document.filename("csv"), type: "text/csv; charset=utf-8"
    else
      send_data document.render, filename: document.filename("pdf"), type: "application/pdf", disposition: "inline"
    end
  end

  private

  def dashboard_document_filters
    params.permit(order_category_ids: [], buyer_category_ids: [], buyer_ids: [], shipping_method_ids: [])
          .to_h.transform_values { |ids| ids.reject(&:blank?) }.compact_blank
  end
    end
  end
end
