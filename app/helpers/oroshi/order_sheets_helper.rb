# frozen_string_literal: true

module Oroshi
  module OrderSheetsHelper
    # Status => [pill class, icon]. Text always goes with the color.
    ORDER_SHEET_STATUS_STYLE = {
      "pending" => [ "is-muted", "hourglass" ],
      "processing" => [ "is-teal", "arrow-repeat" ],
      "ready_for_review" => [ "is-warn", "eye" ],
      "confirmed" => [ "is-success", "check-circle" ],
      "failed" => [ "is-danger", "exclamation-triangle" ]
    }.freeze

    def order_sheet_status_pill(scan)
      style, icon_name = ORDER_SHEET_STATUS_STYLE.fetch(scan.status)
      tag.span(class: "fk-pill #{style}") { icon(icon_name) + t("oroshi.order_sheets.status.#{scan.status}") }
    end
  end
end
