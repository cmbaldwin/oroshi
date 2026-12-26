# frozen_string_literal: true

class Oroshi::OrdersController < Oroshi::ApplicationController
  # Dashboard tabs, their sub-frames and document exports (read-only views)
  DASHBOARD_ACTIONS = %i[orders templates supply_usage production shipping sales revenue
                         shipping_chart shipping_list shipping_slips dashboard_document
                         supply_volumes product_inventories production_view buyer_sales].freeze

  include Oroshi::CalendarHelpers
  include Oroshi::OrdersDashboard::Shared
  include Oroshi::OrdersDashboard::Ransack
  include Oroshi::OrdersDashboard::OrderEntry
  include Oroshi::OrdersDashboard::TemplateView
  include Oroshi::OrdersDashboard::SupplyUsage
  include Oroshi::OrdersDashboard::Production
  include Oroshi::OrdersDashboard::Shipping
  include Oroshi::OrdersDashboard::Sales
  include Oroshi::OrdersDashboard::Revenue
  include Oroshi::OrdersDashboard::Documents

  # Authorization callbacks
  before_action :authorize_order, only: %i[show update destroy]
  # 注文表 rows load through edit; employees (read-only) get a read-only row
  before_action :authorize_order_show, only: %i[edit]
  before_action :authorize_order_update, only: %i[quantity_update price_update]
  before_action :authorize_order_create, only: %i[new new_entry create new_order_from_template destroy_template]
  before_action :authorize_order_index, only: %i[index search calendar calendar_orders] + DASHBOARD_ACTIONS

  # GET /oroshi/orders/:date
  def index; end

  # GET /oroshi/orders/search
  def search
    @q = search_scope.ransack(ransack_search_params)
    @orders = @q.result(distinct: true).includes(:buyer, :product_variation, :product,
                                                 :shipping_method, :shipping_organization,
                                                 :shipping_receptacle).group_by(&:buyer)
  end

  # GET /oroshi/orders/1
  def show
    show_orders_modal
  end

  # GET /oroshi/orders/calendar
  def calendar
    render turbo_stream: [
      turbo_stream.replace("orders_modal_content",
                           partial: "oroshi/orders/modal/calendar")
    ]
  end

  # GET /oroshi/orders/calendar/orders
  def calendar_orders
    start_date = params[:start] ? Time.zone.parse(params[:start]) : Time.zone.today.beginning_of_month
    end_date = params[:end] ? Time.zone.parse(params[:end]) : Time.zone.today.end_of_month

    query_start = start_date - 7.days
    query_end = end_date + 7.days

    @orders_by_date = Oroshi::Order.non_template.where(shipping_date: query_start..query_end)
                                   .group(:shipping_date)
                                   .count

    @range = start_date.to_date..end_date.to_date
    @holidays = japanese_holiday_background_events(@range)

    render "oroshi/orders/modal/calendar/orders", formats: :json
  end

  # GET /oroshi/orders/new
  def new
    @order = Oroshi::Order.new
    show_orders_modal
  end

  def new_order_from_template
    create_new_order_from_template
    if @order.save
      @order.update(order_categories: @order_template.order_categories)
      respond_to(&:turbo_stream)
    else
      # Re-render the template row with the validation errors (the row lives in the 注文表, not the modal)
      @date = @order.shipping_date || Time.zone.today
      render turbo_stream: turbo_stream.replace(view_context.dom_id(@order_template),
                                                partial: "oroshi/orders/dashboard/orders/template",
                                                locals: { order_template: @order_template,
                                                          errors: @order.errors.full_messages }),
             status: :unprocessable_entity
    end
  end

  # GET /oroshi/orders/new: full-page entry (/orders/:date/new stays the modal)
  def new_entry
    @date = parse_entry_date(params[:date])
    @order = Oroshi::Order.new(shipping_date: @date)
    render :entry_form
  end

  # GET /oroshi/orders/1/edit
  # The 注文表 row loads this into its own Turbo Frame (inline quantities);
  # any other visit opens the full-page form. Read-only roles only get the row.
  def edit
    return if request.headers["Turbo-Frame"] == helpers.dom_id(@order) || !policy(@order).update?

    render_entry_form
  end

  # POST /oroshi/orders
  def create
    # Order_category can only be saved if the order already has an ID
    @order = Oroshi::Order.new(order_params_without_order_catergory_ids)
    if @order.save
      @date = @order.shipping_date
      resave_with_order_categories
      redirect_from_entry_page(:created) if from_entry_page?
    else
      set_input_vars
      render_form_errors
    end
  end

  # PATCH/PUT /oroshi/orders/1
  def update
    if order_params.delete(:copy_template) == "1"
      if !new_template_from_order
        render_form_errors
      elsif from_entry_page?
        redirect_from_entry_page(:template_created)
      end
    elsif @order.update(order_params)
      return redirect_from_entry_page(:updated) if from_entry_page?

      turbo_stream.replace("oroshi_order_#{@order.id}",
                           partial: "oroshi/orders/order",
                           locals: { order: @order })
    else
      render_form_errors
    end
  end

  def new_template_from_order
    template_order = @order.dup
    template_order.assign_attributes(order_params_without_order_catergory_ids.except(:copy_template))
    template_order.status = :estimate
    template_order.payment_receipt_id = nil
    template_order.is_order_template = true # set as template to trigger template creation callback
    template_order.order_template = nil # remove association to original order
    unless template_order.save
      @order = template_order
      return false
    end

    # Categories go on the copy (they can only be saved once it has an id), never on the original
    template_order.update(order_categories: Oroshi::OrderCategory.where(id: order_params[:order_category_ids]))
    true
  end

  # DELETE /oroshi/orders/1
  def destroy
    @order_template = @order.associable_template
    @order.stored_associable_template = @order_template
    @order.destroy
  end

  # DELETE /oroshi/orders/template/template_id
  def destroy_template
    order_template = Oroshi::OrderTemplate.find(params[:template_id])
    order_template.destroy
    render turbo_stream: [
      turbo_stream.remove(order_template)
    ]
  end

  private

  def show_orders_modal(options = {})
    render turbo_stream: [
      turbo_stream.replace("orders_modal_content", partial: "orders_modal_form")
    ], **options
  end

  # The full-page form posts return_to=page; the modal does not.
  def from_entry_page?
    params[:return_to] == "page"
  end

  def redirect_from_entry_page(message)
    redirect_to orders_path(date: @order.shipping_date),
                notice: t("oroshi.order_entry.#{message}"), status: :see_other
  end

  def render_form_errors
    return render_entry_form(status: :unprocessable_entity) if from_entry_page?

    show_orders_modal(status: :unprocessable_entity)
  end

  def render_entry_form(**options)
    @date = @order.shipping_date || Time.zone.today
    render :entry_form, formats: :html, **options
  end

  def parse_entry_date(raw)
    raw.present? ? Date.parse(raw.to_s) : Time.zone.today
  rescue Date::Error
    Time.zone.today
  end

  def order_params_without_order_catergory_ids
    order_params.except(:order_category_ids)
  end

  def resave_with_order_categories
    @order.order_categories = Oroshi::OrderCategory.where(id: order_params[:order_category_ids])
    @order.save
  end

  def new_order_from_template_params
    oroshi_params(:order).permit(:shipping_date, :item_quantity, :receptacle_quantity, :freight_quantity)
  end

  def create_new_order_from_template
    @order_template = Oroshi::OrderTemplate.find(params[:template_id])
    @order = @order_template.order.dup
    @order.assign_attributes(new_order_from_template_params)
    @order.product_inventory = nil # reset product inventory or else manufacure date set through association will fail
    reset_switches
    return if @order.shipping_date.blank? # fails validation; the row is re-rendered with the error

    @order.arrival_date = @order.shipping_date + @order_template.shipping_arrival_difference
    set_production_dates
  end

  def set_production_dates
    template_order = @order_template.order
    return if template_order.manufacture_date.blank? || template_order.expiration_date.blank?

    manufacture_date_distance = (template_order.manufacture_date - template_order.shipping_date).to_i
    expiration_date_distance = (template_order.expiration_date - template_order.manufacture_date).to_i
    @order.manufacture_date = @order.shipping_date + manufacture_date_distance
    @order.expiration_date = @order.manufacture_date + expiration_date_distance
  end

  def reset_switches
    # remove the order template association and make sure the order is not saved as a template
    @order.is_order_template = false
    @order.order_template = nil
    @order.status = :estimate
    @order.payment_receipt_id = nil
    # templates cannot be bundled by default
    @order.bundled_with_order_id = nil
    @order.bundled_shipping_receptacle = false
  end

  # Pundit authorization methods
  def authorize_order
    authorize @order
  end

  def authorize_order_show
    authorize @order, :show?
  end

  def authorize_order_update
    authorize @order, :update?
  end

  def authorize_order_create
    authorize Oroshi::Order, :create?
  end

  def authorize_order_index
    authorize Oroshi::Order, :index?
  end
end
