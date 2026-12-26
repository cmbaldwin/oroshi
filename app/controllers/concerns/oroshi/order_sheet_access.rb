# frozen_string_literal: true

# Access rules shared by every order sheet controller, on top of STAFF_AREAS.
# Deny by default: any action that is not a plain read needs write permission, so a
# new action is closed to employees until someone decides otherwise.
#
#   admin, vip  everything
#   employee    read pages, files and printouts (not the new/edit forms)
#   others      nothing
module Oroshi::OrderSheetAccess
  extend ActiveSupport::Concern

  FORM_ACTIONS = %w[new edit].freeze
  AI_REQUESTS_PER_HOUR = 30

  included do
    before_action :authorize_order_sheets
  end

  class_methods do
    # Guards the actions that send something to the AI: scanning must be switched on,
    # demo accounts are refused, and each user has one hourly budget across controllers.
    def sends_to_ai(only:)
      before_action :require_ai_access, only: only
      rate_limit to: AI_REQUESTS_PER_HOUR, within: 1.hour, by: -> { current_user.id },
                 with: -> { deny_access(:rate_limited) }, scope: "oroshi/order_sheets", only: only
    end
  end

  private

  # The record class whose policy decides; override per controller.
  def order_sheet_model = Oroshi::OrderSheetScan

  def authorize_order_sheets
    reading = read_request? && !action_name.in?(FORM_ACTIONS)
    authorize order_sheet_model, reading ? :index? : :create?
  end

  def require_ai_access
    return deny_access(:scanning_off) unless Oroshi.configuration.order_sheet_scanning

    deny_access(:demo_account) if current_user.respond_to?(:demo_account?) && current_user.demo_account?
  end
end
