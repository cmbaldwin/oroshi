# frozen_string_literal: true

# Order sheet hub: counters, shortcuts and the latest scans.
class Oroshi::OrderSheetsController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess

  # GET /oroshi/order_sheets
  def index
    scans = Oroshi::OrderSheetScan.kept
    @review_count = scans.ready_for_review.count
    @failed_count = scans.failed.count
    @rule_count = Oroshi::OrderSheetRule.in_effect.count
    @proposal_count = Oroshi.configuration.order_sheet_rule_proposals ? Oroshi::OrderSheetRule.proposals.size : 0
    @active_layout = Oroshi::OrderSheetLayout.current
    @recent_scans = scans.newest_first.includes(:layout).with_attached_file.limit(6)
  end
end
