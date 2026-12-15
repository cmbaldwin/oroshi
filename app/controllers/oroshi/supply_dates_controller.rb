# frozen_string_literal: true

class Oroshi::SupplyDatesController < Oroshi::ApplicationController
  include SupplyPriceAssignment

  before_action :set_supply_dates
  before_action :set_supplier_organizations
  before_action :set_entry_vars, only: %i[entry]

  # GET /oroshi/supply_dates/:date
  def show; end

  # GET /oroshi/supply_dates/:date/entry/:supplier_organization_id/:supply_reception_time_id
  def entry; end

  # GET /oroshi/supply_dates/:date/checklist/:region_id/:supply_reception_time_ids
  # Renders the Typst 供給・受入チェック表 in-request and opens it inline (paper: a4 | b4).
  def checklist
    return head :not_found unless Oroshi::SupplyDate.exists?(date: params[:date])

    document = Oroshi::Documents::SupplyCheck.new(params[:date], [ params[:subregion_ids] ],
                                                  params[:supply_reception_time_ids].to_s.split("/"),
                                                  paper: params[:paper].presence)
    filename = "#{t('oroshi.supply_dates.pdf.filename')} #{params[:date]}.pdf"
    send_data document.render, filename: filename, type: "application/pdf", disposition: "inline"
  end

  def supply_price_actions
    render_modal("oroshi/supplies/modal/supply_price_actions")
  end

  def supply_invoice_actions
    @invoice = Oroshi::Invoice.new(
      start_date: @dates.first, end_date: @dates.last, supply_dates: @supply_dates, send_email: true
    )
    render_modal("oroshi/supplies/modal/supply_invoice_actions")
  end

  def set_supply_prices
    process_price_assignments
    render_modal("oroshi/supplies/modal/supply_price_results")
  end

  private

  # Only allow a list of trusted parameters through.

  def entry_params
    params.permit(:date, :supplier_organization_id, :supply_reception_time_id)
  end

  def supply_date_params
    oroshi_params(:supply_date)
          .permit(:date)
  end

  # NOTE: permit! is used for dynamic supply prices with varying product IDs.
  # Prices are validated by Oroshi::Supply model before saving.
  # Access restricted to authenticated users with proper authorization.
  def supply_prices_params
    params.permit!
  end

  # Use callbacks to share common setup or constraints between actions.

  def set_supply_dates
    date = params[:date]
    # Collection actions (price/invoice modals) take ?supply_dates[]=...; with none
    # given they render an empty modal instead of raising on nil.
    @dates = Array(params[:supply_dates]).compact_blank
    if date
      @supply_date = Oroshi::SupplyDate.find_or_create_by(date: params[:date])
    else
      @supply_dates = Oroshi::SupplyDate.where(date: @dates).order(:date)
    end
  end

  # The price tool only lists organizations with supply in the selected range; every other
  # screen lists all active organizations.
  def set_supplier_organizations
    @supplier_organizations = Oroshi::SupplierOrganization.active.by_subregion.by_supplier_count
                                                  .includes(:supply_reception_times)
    return unless @supply_dates && action_name.in?(%w[supply_price_actions set_supply_prices])

    ids = Oroshi::SupplierOrganization.joins(:supply_dates).where(oroshi_supply_dates: { id: @supply_dates.select(:id) })
                                      .distinct.pluck(:id)
    @supplier_organizations = @supplier_organizations.where(id: ids)
  end

  # Supply Entry Page Setup
  def set_entry_vars
    @supplier_organization = Oroshi::SupplierOrganization.includes(suppliers: [ supply_type_variations: :supply_type ])
                                                         .find(params[:supplier_organization_id])
    @supply_reception_time = Oroshi::SupplyReceptionTime.find(params[:supply_reception_time_id])
    @supply_type_variations = @supplier_organization.suppliers.map(&:supply_type_variations).flatten.uniq
    @supplies = Oroshi::Supply
                .includes(:supplier, :supply_type_variation, :supply_date, :supply_reception_time)
                .where(supply_date: @supply_date, supply_reception_time: @supply_reception_time,
                       supplier: @supplier_organization.suppliers)
  end

  def render_modal(path)
    respond_to do |format|
      format.turbo_stream do
        render "oroshi/supplies/modal/replace_supply_modal", locals: { path: path }
      end
      format.html {
        render partial: "oroshi/supplies/modal/frame_wrapper", locals: { path: path }
      }
    end
  end
end
