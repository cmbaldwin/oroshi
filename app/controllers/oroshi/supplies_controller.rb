# frozen_string_literal: true

require "csv"
require "net/http"
require "openssl"
require "holiday_jp"

class Oroshi::SuppliesController < Oroshi::ApplicationController
  include Oroshi::CalendarHelpers
  before_action :set_supply
  before_action :set_supply_dates, only: %i[index]

  # Authorization callbacks
  before_action :authorize_supply_index, only: %i[index]
  before_action :authorize_supply, only: %i[show update]
  before_action :authorize_supply_create, only: %i[create]

  # GET /oroshi/supplies
  # GET /oroshi/supplies.json
  def index; end

  # GET /oroshi/supplies/1
  def show; end

  # POST /oroshi/supplies
  def create
    @supply = Oroshi::Supply.new(supply_params)
    @supply.save
    head :ok
  end

  # PATCH/PUT /oroshi/supplies/1
  def update
    return deny_access if @supply.locked? && current_user&.supplier?

    @supply.update(supply_params)
    head :ok
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_supply
    id = params[:id] || params[:supply_id]
    @supply = id ? Oroshi::Supply.find(id) : Oroshi::Supply.new
  end

  def fetch_supply_range(start_date, end_date)
    offset = 14.days
    start_date = Date.strptime(start_date) if start_date
    start_date ||= Time.zone.today.at_beginning_of_month - offset
    end_date = Date.strptime(end_date) if end_date
    end_date ||= Time.zone.today.end_of_month + offset
    start_date..end_date
  end

  def set_supply_dates
    range = fetch_supply_range(calendar_params["start"], calendar_params["end"])
    @invoices = Oroshi::Invoice.where("start_date IN (?) OR end_date IN (?)", range, range)
    @supply_dates = Oroshi::SupplyDate
                    .includes(supply_date_supply_type_variations: { supply_type_variation: :supply_type })
                    .where(date: range)
    @holidays = japanese_holiday_background_events(range)
  end

  def calendar_params
    params.permit(:place, :start, :end, :_, :format)
  end

  # Only allow a list of trusted parameters through.
  # Forms post `supply` (engine param_key); older callers post `oroshi_supply`.
  def supply_params
    permitted = %i[supply_date_id supply_type_variation_id supply_reception_time_id
                   supplier_id quantity entry_index]
    permitted << :price unless current_user&.supplier?
    oroshi_params(:supply).permit(*permitted)
  end

  # Pundit authorization methods
  def authorize_supply
    authorize @supply
  end

  def authorize_supply_create
    authorize Oroshi::Supply, :create?
  end

  def authorize_supply_index
    authorize Oroshi::Supply, :index?
  end
end
