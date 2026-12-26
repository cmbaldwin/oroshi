# frozen_string_literal: true

# Order sheet layouts: draft -> publish -> locked. A locked layout is copied to a
# new version instead of being redrawn.
class Oroshi::OrderSheetLayoutsController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess

  Grid = Oroshi::OrderSheets::LayoutGrid

  before_action :set_layout, only: %i[show edit update destroy print publish copy archive unarchive]
  before_action :require_draft, only: %i[edit update]

  # GET /order_sheets/layouts
  def index
    @show_archived = params[:archived].present?
    scope = @show_archived ? Oroshi::OrderSheetLayout.archived : Oroshi::OrderSheetLayout.kept
    @layouts = scope.order(active: :desc, id: :desc).to_a
    @used_ids = Oroshi::OrderSheetScan.where(layout_id: @layouts.map(&:id)).distinct.pluck(:layout_id)
  end

  def show
    load_summary
  end

  # A blank draft.
  def new
    @layout = Oroshi::OrderSheetLayout.new
    @grid = Grid.new("rows" => 24, "pairs" => 5)
  end

  def create
    attributes = oroshi_params(:order_sheet_layout).permit(:name, :rows, :pairs, :paper, :orientation)
    @grid = Grid.new(attributes.except(:name).to_h.merge("cells" => {}))
    @layout = build_layout(attributes[:name], @grid.to_h)

    if @grid.valid? && @layout.save
      redirect_to edit_order_sheet_layout_path(@layout), status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @buyers = Oroshi::Buyer.active.order(:handle)
    @products = Oroshi::Product.active.includes(:product_variations).order(:position, :id)
    @errors = Grid.new(@layout.grid).errors
  end

  # The editor's save: JSON { name:, grid: }.
  def update
    return render_errors([], 413) if request.raw_post.bytesize > Grid::MAX_BYTES

    body = JSON.parse(request.raw_post)
    grid = Grid.new(body.is_a?(Hash) ? body["grid"] : nil)
    return render_errors(grid.errors) unless grid.valid?

    @layout.assign_attributes(grid: grid.to_h, name: body["name"].to_s.strip.presence)
    return render_errors(model_errors) unless @layout.save

    render json: { grid: grid.to_h, sections: grid.sections.size }
  rescue JSON::ParserError
    head :bad_request
  end

  # Only a layout that was never used can go, and the version must be typed.
  def destroy
    if @layout.locked?
      redirect_to order_sheet_layout_path(@layout), alert: t(".in_use"), status: :see_other
    elsif params[:confirm_version].to_s.strip != @layout.version
      redirect_to order_sheet_layout_path(@layout), alert: t(".type_version", version: @layout.version),
                                                    status: :see_other
    else
      @layout.destroy!
      redirect_to order_sheet_layouts_path, notice: t(".deleted", version: @layout.version), status: :see_other
    end
  end

  def print
    document = Oroshi::Documents::OrderSheet.new(@layout)
    send_data document.render, filename: "order-sheet-#{@layout.version}.pdf", type: "application/pdf",
                               disposition: "inline"
  end

  def publish
    grid = Grid.new(@layout.grid)
    problem = if @layout.archived? then t(".archived")
    elsif !grid.valid? then grid.errors.first["message"]
    elsif grid.sections.empty? then t(".no_sections")
    end
    return redirect_to order_sheet_layout_path(@layout), alert: problem, status: :see_other if problem

    @layout.publish!
    redirect_to order_sheet_layout_path(@layout), notice: t(".published", version: @layout.version), status: :see_other
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    redirect_to order_sheet_layout_path(@layout), alert: t(".race"), status: :see_other
  end

  def copy
    layout = build_layout(@layout.name, @layout.grid)
    layout.save!
    redirect_to edit_order_sheet_layout_path(layout), notice: t(".copied", from: @layout.version, to: layout.version),
                                                      status: :see_other
  end

  def archive
    if @layout.active?
      redirect_to order_sheet_layout_path(@layout), alert: t(".active"), status: :see_other
    else
      @layout.update!(archived_at: Time.current)
      redirect_to order_sheet_layouts_path, notice: t(".archived", version: @layout.version), status: :see_other
    end
  end

  def unarchive
    @layout.update!(archived_at: nil)
    redirect_to order_sheet_layout_path(@layout), notice: t(".restored", version: @layout.version), status: :see_other
  end

  def build_default
    result = Oroshi::OrderSheets::DefaultLayout.call
    return redirect_to order_sheet_layouts_path, alert: t(".no_products"), status: :see_other unless result

    layout = build_layout(t(".name"), result.grid)
    layout.save!
    notice = result.left_out.positive? ? t(".built_partly", count: result.left_out) : t(".built")
    redirect_to edit_order_sheet_layout_path(layout), notice: notice, status: :see_other
  end

  private

  def order_sheet_model = Oroshi::OrderSheetLayout

  def set_layout
    @layout = Oroshi::OrderSheetLayout.find(params[:id])
  end

  def require_draft
    return unless @layout.locked? || @layout.archived?

    # The editor URL of a locked layout shows it read-only (the page says why).
    if request.get? || request.head?
      load_summary
      render :show
    else
      render_errors([ { cell: nil, code: "locked", message: t("oroshi.order_sheets.layouts.locked") } ])
    end
  end

  def load_summary
    grid = Grid.new(@layout.grid)
    @sections = grid.sections
    @errors = grid.errors
  end

  def build_layout(name, grid)
    Oroshi::OrderSheetLayout.new(version: Oroshi::OrderSheetLayout.next_version, name: name.presence, grid: grid,
                                 created_by: current_user)
  end

  def model_errors
    @layout.errors.full_messages.map { |message| { cell: nil, code: "invalid", message: message } }
  end

  def render_errors(errors, status = :unprocessable_entity)
    render json: { errors: errors }, status: status
  end
end
