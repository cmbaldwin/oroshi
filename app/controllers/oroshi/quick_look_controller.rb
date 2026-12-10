# frozen_string_literal: true

class Oroshi::QuickLookController < Oroshi::ApplicationController
  # GET /oroshi/quick_look
  def index
    return authentication_notice unless policy(Oroshi::Order).index?

    authorize Oroshi::Order, :index?
    @date = parse_date || Time.zone.today
    @quick_look = Oroshi::QuickLook.new(date: @date)
  end

  private

  def parse_date
    Date.iso8601(params[:date]) if params[:date].present?
  rescue Date::Error
    nil
  end
end
