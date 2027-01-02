# frozen_string_literal: true

class Oroshi::PaymentReceiptsController < Oroshi::ApplicationController
  include Oroshi::PaymentReceiptsDashboard::Ransack

  ENTRY_TEMPLATE = "oroshi/payment_receipts/dashboard/quick_entry/buyer_outstanding"
  SEARCH_KEYS = [ :deposit_date_gteq, :deposit_date_lteq, :id_eq, { buyer_id_in: [] } ].freeze

  before_action :filter_payment_receipt_adjustments, only: %i[create update]
  before_action :convert_date_formats, only: %i[create update]
  before_action :set_payment_receipt, only: %i[edit update destroy]

  # GET /oroshi/payment_receipts
  def index
    @payment_receipts = Oroshi::PaymentReceipt.all
  end

  # GET /oroshi/payment_receipts/new
  # Create is the 入金 dashboard single_entry tab.
  def new
    redirect_to oroshi_payment_receipts_single_entry_path
  end

  # GET /oroshi/payment_receipts/quick_entry
  def quick_entry
    load_buyers_with_outstanding_payments
    render "oroshi/payment_receipts/dashboard/quick_entry"
  end

  # GET /oroshi/payment_receipts/single_entry
  def single_entry
    @payment_receipt = Oroshi::PaymentReceipt.new
    render "oroshi/payment_receipts/dashboard/single_entry"
  end

  # GET /oroshi/payment_receipts/search
  def search
    @q = Oroshi::PaymentReceipt.ransack(params[:q])
    @payment_receipts = @q.result(distinct: true).includes(:buyer, payment_receipt_adjustments: :payment_receipt_adjustment_type)
    @search_params = search_query_params
    render "oroshi/payment_receipts/dashboard/search"
  end

  # GET /oroshi/payment_receipts/buyer/:buyer_id
  def buyer_outstanding
    @payment_receipt = Oroshi::PaymentReceipt.new(buyer_id: params[:buyer_id])
    render ENTRY_TEMPLATE
  end

  # GET /oroshi/payment_receipts/buyer_outstanding_list
  def buyer_outstanding_list
    load_buyers_with_outstanding_payments
    render partial: "oroshi/payment_receipts/dashboard/quick_entry/buyer_outstanding_list"
  end

  # POST /oroshi/payment_receipts
  def create
    @payment_receipt = Oroshi::PaymentReceipt.new(payment_receipt_params.except(:order_ids))
    saved = Oroshi::PaymentReceipt.transaction do
      @payment_receipt.save && sync_orders
    end
    respond_with_entry(saved, t(".success", id: @payment_receipt.id))
  end

  # GET /oroshi/payment_receipts/1/edit
  def edit
    @search_params = search_query_params
  end

  # PATCH/PUT /oroshi/payment_receipts/1
  def update
    saved = Oroshi::PaymentReceipt.transaction do
      @payment_receipt.update(payment_receipt_params.except(:order_ids)) && sync_orders
    end
    respond_with_entry(saved, t(".success", id: @payment_receipt.id))
  end

  # DELETE /oroshi/payment_receipts/1
  def destroy
    @payment_receipt.destroy!
    notice = t(".success", id: @payment_receipt.id)
    if (search = search_query_params)
      redirect_to payment_receipts_search_path(q: search), notice: notice, status: :see_other
    else
      redirect_to payment_receipts_path, notice: notice, status: :see_other
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_payment_receipt
    id = params[:id] || params[:payment_receipt_id]
    @payment_receipt = id ? Oroshi::PaymentReceipt.find(id) : Oroshi::PaymentReceipt.new
  end

  def load_buyers_with_outstanding_payments
    @unique_buyers_with_outstanding_payments = Oroshi::Buyer.active.joins(:orders)
                                                            .merge(Oroshi::Order.payment_orphans)
                                                            .merge(Oroshi::Order.non_template)
                                                            .distinct
  end

  # Re-render the entry card (in the `buyer_payment_entry` frame) with feedback.
  def respond_with_entry(saved, success_message)
    if saved
      @message = success_message
      load_buyers_with_outstanding_payments
      render ENTRY_TEMPLATE
    else
      @selected_order_ids = Array(payment_receipt_params[:order_ids]).map(&:to_i)
      @error_message = t("oroshi.payment_receipts.messages.save_failed")
      render ENTRY_TEMPLATE, status: :unprocessable_entity
    end
  end

  # Zero-amount adjustments are dropped (new) or marked for destruction (saved).
  def filter_payment_receipt_adjustments
    receipt_params = params[:payment_receipt] || params[:oroshi_payment_receipt]
    adjustments = receipt_params && receipt_params[:payment_receipt_adjustments_attributes]
    return unless adjustments

    adjustments.each_key.to_a.each do |key|
      adjustment = adjustments[key]
      next unless adjustment[:amount].to_f.zero?

      if adjustment[:id].present?
        adjustment[:_destroy] = "1"
      else
        adjustments.delete(key)
      end
    end
  end

  def convert_date_formats
    convert_date_format(:deposit_date)
    convert_date_format(:issue_date)
    convert_date_format(:deadline_date)
  end

  def convert_date_format(date_param_key)
    # Forms post `payment_receipt[...]` (engine param_key); older callers `oroshi_payment_receipt[...]`.
    receipt_params = oroshi_params(:payment_receipt)
    japanese_date = receipt_params[date_param_key]
    return if japanese_date.blank?

    receipt_params[date_param_key] = Date.strptime(japanese_date, "%Y年%m月%d日").strftime("%Y-%m-%d")
  rescue ArgumentError
    # Already ISO (or invalid): leave it for model validation.
  end

  # Only allow a list of trusted parameters through.
  def payment_receipt_params
    @payment_receipt_params ||= oroshi_params(:payment_receipt).permit(
      :buyer_id, :deposit_date, :total, :payment_receipt_adjustment_type_id,
      :deposit_total, :note, :issue_date, :deadline_date,
      order_ids: [],
      payment_receipt_adjustments_attributes: %i[id payment_receipt_adjustment_type_id amount note _destroy]
    ).tap do |whitelisted|
      whitelisted[:order_ids] = whitelisted[:order_ids].reject(&:blank?) if whitelisted[:order_ids]
    end
  end

  # Make the receipt's orders exactly the submitted selection. Only the buyer's
  # own orders that are unpaid or already on this receipt can be linked.
  # When the form sends no `order_ids` key at all the links are left alone.
  def sync_orders
    return true unless payment_receipt_params.key?(:order_ids)

    selected = Oroshi::Order.non_template
                            .where(id: payment_receipt_params[:order_ids], buyer_id: @payment_receipt.buyer_id)
                            .where(payment_receipt_id: [ nil, @payment_receipt.id ])
    @payment_receipt.orders.where.not(id: selected.select(:id)).update_all(payment_receipt_id: nil)
    selected.update_all(payment_receipt_id: @payment_receipt.id)
    @payment_receipt.orders.reset
    true
  end

  # The search conditions to return to (search results' edit/delete links).
  def search_query_params
    return unless params[:q].respond_to?(:permit)

    params[:q].permit(*SEARCH_KEYS).to_h.presence
  end
end
