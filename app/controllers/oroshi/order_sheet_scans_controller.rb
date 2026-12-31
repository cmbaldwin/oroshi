# frozen_string_literal: true

# Scanned order sheets: upload, review next to the file, and turn into orders.
# The rows themselves are edited in OrderSheetScanItemsController.
class Oroshi::OrderSheetScansController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess
  sends_to_ai only: %i[create extract]

  Check = Oroshi::OrderSheets::UploadCheck
  Confirm = Oroshi::OrderSheets::Confirm

  TABS = { "review" => %w[pending processing ready_for_review], "confirmed" => %w[confirmed], "failed" => %w[failed],
           "archived" => nil }.freeze
  LIST_LIMIT = 100 # ponytail: newest 100 per tab, paginate when someone needs older ones

  before_action :set_scan, except: %i[index new create]

  # GET /order_sheets/scans
  def index
    @tab = params[:tab].to_s.presence_in(TABS.keys) || "review"
    scans = Oroshi::OrderSheetScan
    scans = TABS[@tab] ? scans.kept.where(status: TABS[@tab]) : scans.archived
    @scans = scans.newest_first.with_attached_file.limit(LIST_LIMIT).to_a
    @flagged = Oroshi::OrderSheetScanItem.where(scan_id: @scans.map(&:id), needs_review: true, skip: false).group(:scan_id).count
  end

  def new
    @layout = Oroshi::OrderSheetLayout.current
  end

  # One scan per file. Good files are read even when others are refused.
  def create
    files = Array.wrap(params[:files]).select { |file| file.respond_to?(:original_filename) }
    layout = Oroshi::OrderSheetLayout.current
    problem = upload_problem(files, layout)
    return redirect_to(new_order_sheet_scan_path, alert: problem, status: :see_other) if problem

    refused = []
    scans = files.filter_map do |file|
      result = Check.call(file)
      result.ok? ? start_scan(result, layout) : (refused << "#{result.filename}: #{helpers.order_sheet_error(result.error)}") && nil
    end
    flash[:alert] = refused.join(" / ") if refused.any?
    flash[:notice] = t(".started", count: scans.size) if scans.any?
    redirect_to(uploaded_path(scans), status: :see_other)
  end

  def show
    load_review
  end

  def edit
    redirect_to order_sheet_scan_path(@scan)
  end

  # The date and the sections to leave out.
  def update
    saved = change_scan { assign_scan(oroshi_params(:order_sheet_scan)) }
    redirect_to order_sheet_scan_path(@scan), alert: (t("oroshi.order_sheets.review.closed") unless saved), status: :see_other
  end

  # Deletes the sheet and its file; orders made from it stay.
  def destroy
    @scan.destroy!
    redirect_to order_sheet_scans_path, notice: t(".deleted"), status: :see_other
  end

  # The only way to the uploaded file. Its type was checked on upload and is checked again here.
  def file
    blob = @scan.file.blob
    return head(:not_found) unless blob && blob.content_type.in?(Check::TYPES)

    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["Cache-Control"] = "private, no-store"
    send_data blob.download, type: blob.content_type, disposition: "inline", filename: blob.filename.to_s
  rescue ActiveStorage::FileNotFoundError
    head :not_found
  end

  # The plan panel, for other choices or after a row changed.
  def plan
    return redirect_to(order_sheet_scan_path(@scan)) unless @scan.ready_for_review?

    @plan = Oroshi::OrderSheets::Plan.new(@scan, choices: choices)
  end

  # Reads the sheet again, with another layout when one is chosen.
  def extract
    layout = Oroshi::OrderSheetLayout.kept.find_by(id: params[:layout_id]) if params[:layout_id].present?
    allowed = !@scan.archived? && @scan.rereadable? && Oroshi.configuration.order_sheet_scanning?
    use_layout(layout) if allowed && layout && layout != @scan.layout
    started = allowed && @scan.request_extraction!
    redirect_to order_sheet_scan_path(@scan), alert: (t(".not_started") unless started), status: :see_other
  end

  def confirm
    Confirm.call(@scan, user: current_user, digest: params[:digest].to_s, choices: choices)
    redirect_to order_sheet_scan_path(@scan), notice: t(".confirmed"), status: :see_other
  rescue Confirm::PlanChanged
    review_again t(".plan_changed")
  rescue Confirm::InvalidOrder => error
    review_again error.message
  rescue Confirm::AlreadyConfirmed
    redirect_to order_sheet_scan_path(@scan), alert: t(".already_confirmed"), status: :see_other
  rescue Confirm::NotReady
    redirect_to order_sheet_scan_path(@scan), alert: t(".not_ready"), status: :see_other
  end

  def archive
    @scan.update!(archived_at: Time.current)
    redirect_to order_sheet_scans_path, notice: t(".archived"), status: :see_other
  end

  def unarchive
    @scan.update!(archived_at: nil)
    redirect_to order_sheet_scan_path(@scan), status: :see_other
  end

  private

  def set_scan
    @scan = Oroshi::OrderSheetScan.find(params[:id])
  end

  def upload_problem(files, layout)
    return t(".no_files") if files.empty?
    return helpers.order_sheet_error(:too_many_files) if files.size > Check::MAX_FILES
    return helpers.order_sheet_error(:not_configured) unless Oroshi.configuration.order_sheet_scanning?

    helpers.order_sheet_error(:no_layout) unless layout
  end

  def start_scan(result, layout)
    scan = Oroshi::OrderSheetScan.create!(file: result.attachment, layout: layout, uploaded_by: current_user,
                                          excluded_sections: skipped_sections(layout))
    scan.request_extraction!
    scan
  end

  def uploaded_path(scans)
    return new_order_sheet_scan_path if scans.empty?

    scans.one? ? order_sheet_scan_path(scans.first) : order_sheet_scans_path
  end

  def skipped_sections(layout)
    Oroshi::OrderSheets::SheetMatrix.sections(layout).values.select { |section| section["skip"] }.pluck("key")
  end

  def use_layout(layout)
    @scan.update!(layout: layout, layout_pinned: true, excluded_sections: skipped_sections(layout))
  end

  # Yields with the scan locked; false when it can no longer be changed.
  def change_scan
    @scan.with_lock do
      next false unless helpers.order_sheet_editable?(@scan)

      yield
      true
    end
  end

  def assign_scan(given)
    if given.key?(:shipping_date)
      @scan.shipping_date = given[:shipping_date]
      @scan.date_source = "manual" if @scan.shipping_date_changed?
    end
    if given.key?(:excluded_sections)
      keys = Oroshi::OrderSheets::SheetMatrix.sections(@scan.layout).keys & Array(given[:excluded_sections])
      back = @scan.excluded_sections - keys
      @scan.items.where(section_key: back).update_all(skip: false, updated_at: Time.current) if back.any?
      @scan.excluded_sections = keys
    end
    @scan.save!
  end

  def choices
    given = params[:choices]
    given.respond_to?(:to_unsafe_h) ? given.to_unsafe_h : {}
  end

  def load_review
    @matrix = Oroshi::OrderSheets::SheetMatrix.new(@scan)
    @plan = Oroshi::OrderSheets::Plan.new(@scan, choices: choices) if @scan.ready_for_review?
    @layouts = Oroshi::OrderSheetLayout.kept.order(active: :desc, id: :desc) if @scan.rereadable?
    @orders = confirmed_orders if @scan.confirmed?
  end

  # [snapshot entry, order or nil when it was deleted since]
  def confirmed_orders
    orders = Oroshi::Order.includes(:buyer, :product_variation).where(id: @scan.confirm_snapshot.pluck("order_id")).index_by(&:id)
    @scan.confirm_snapshot.map { |entry| [ entry, orders[entry["order_id"]] ] }
  end

  # Nothing was saved: shows the current plan, with the operator's choices kept.
  def review_again(message)
    flash.now[:alert] = message
    load_review
    render :show, status: :unprocessable_entity
  end
end
