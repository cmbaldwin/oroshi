# frozen_string_literal: true

class Oroshi::ApplicationController < ApplicationController
  include Pundit::Authorization
  # oroshi_*_path helpers; hosts may replace ::ApplicationController (which also includes it)
  include Oroshi::UrlHelper
  helper :all

  # == Who may do what =========================================================
  # Enforced here, not in ::ApplicationController, so it holds under host apps
  # that replace ::ApplicationController entirely (oroshi-moab does).
  #
  #   role        reads (GET/HEAD)                         writes (POST/PATCH/PUT/DELETE)
  #   admin, vip  everything                               everything
  #   employee    every page, PDF and CSV                  nothing
  #   supplier    supply calendar and entry, own supplier  own supplies, own supplier record
  #   user        dashboard and settings pages             nothing
  #   anyone      help center, legal pages, onboarding     skip/resume/dismiss onboarding
  #                                                        (saving onboarding steps: admin, vip)
  #
  # Unapproved user/employee accounts may only read the help center.
  # Pundit policies add the per-record rules (orders, supplies, suppliers);
  # a denial from either answers via #deny_access, never a 500.
  # ===========================================================================

  # Readable by any signed-in account, approved or not.
  OPEN_AREAS = %w[help legal].freeze
  # Orders, money and production: employees read; suppliers and users stay out.
  STAFF_AREAS = %w[orders quick_look invoices payment_receipts payment_receipt_adjustment_types
                   product_inventories production_requests].freeze
  SUPPLY_AREAS = %w[supplies supply_dates].freeze
  # What a supplier may open; :all = every action (writes are then checked per record by Pundit).
  SUPPLIER_AREAS = { "supplies" => :all, "suppliers" => :all, "supply_dates" => %w[show entry] }.freeze
  # POST routes that only render a page.
  READ_ONLY_POSTS = { "supply_dates" => %w[entry] }.freeze
  # GET routes that mutate state (sending email, creating production requests) are writes.
  MUTATING_GETS = { "invoices" => %w[send_mail_now], "production_requests" => %w[convert] }.freeze
  ONBOARDING_SELF_SERVICE = %w[skip resume dismiss_checklist].freeze

  before_action :accept_prefixed_params
  before_action :enforce_role_access
  rescue_from Pundit::NotAuthorizedError, with: :deny_access

  def address_attributes
    %i[id default active name company country_id subregion_id postal_code city address1 address2]
  end

  def check_vip
    return unless respond_to?(:current_user)
    return unless current_user
    return if current_user.admin? || current_user.vip?

    deny_access
  end

  # Engine forms post `supply[...]` (isolate_namespace param_key), while older
  # callers and tests post `oroshi_supply[...]`. Accept either.
  def oroshi_params(key)
    key = key.to_s.delete_prefix("oroshi_")
    params.require(params.key?(key) ? key : "oroshi_#{key}")
  end

  def authentication_notice
    deny_access
  end

  private

  # Forms post `oroshi_order[...]` instead of `order[...]` under hosts that turn
  # off relative model naming. Make both spellings work everywhere.
  def accept_prefixed_params
    params.keys.grep(/\Aoroshi_/).each do |key|
      short = key.delete_prefix("oroshi_")
      params[short] = params[key] unless params.key?(short)
    end
  end

  def enforce_role_access
    user = current_user if respond_to?(:current_user)
    return if user.nil? || oroshi_area.in?(OPEN_AREAS)
    return deny_access(:awaiting_approval) unless approved_for_oroshi?(user)
    return if user.admin? || user.vip?
    # The engine root is a settings page; a supplier's home is the supply calendar.
    if user.supplier? && controller_path == "oroshi/dashboard" && action_name == "index"
      flash.keep
      return redirect_to(supplies_path)
    end

    deny_access(read_request? ? :denied : :read_only) unless role_allows?(user)
  end

  def role_allows?(user)
    return read_request? || action_name.in?(ONBOARDING_SELF_SERVICE) if oroshi_area == "onboarding"
    return supplier_allows? if user.supplier?
    return false unless read_request?

    user.employee? || !oroshi_area.in?(STAFF_AREAS + SUPPLY_AREAS)
  end

  def supplier_allows?
    actions = SUPPLIER_AREAS[oroshi_area]
    return false unless actions == :all || action_name.in?(Array(actions))

    read_request? || supply_param_owned?
  end

  # A supplier may only file supply under a supplier record linked to them. The
  # record being edited is checked by the controller's own `authorize`.
  def supply_param_owned?
    return true unless oroshi_area == "supplies"

    raw = params[:supply] || params[:oroshi_supply]
    supplier_id = raw.is_a?(ActionController::Parameters) || raw.is_a?(Hash) ? raw[:supplier_id] : nil
    return action_name != "create" if supplier_id.blank?

    Oroshi::SupplyPolicy.new(current_user, Oroshi::Supply.new(supplier_id: supplier_id)).create?
  end

  def approved_for_oroshi?(user)
    return true unless user.respond_to?(:approved?)

    user.approved? || !(user.user? || user.employee?)
  end

  def read_request?
    return false if action_name.in?(MUTATING_GETS.fetch(oroshi_area, []))

    request.get? || request.head? || action_name.in?(READ_ONLY_POSTS.fetch(oroshi_area, []))
  end

  def oroshi_area
    controller_path.delete_prefix("oroshi/")
  end

  # HTML: back to the previous page (or the engine root) with an alert flash.
  # Turbo Stream / Turbo Frame / JSON / fetch: 403 with a short message.
  def deny_access(reason = :denied)
    reason = :denied unless reason.is_a?(Symbol) # rescue_from passes the exception
    message = t("oroshi.authorization.#{reason}")

    if request.format.json?
      render json: { error: message }, status: :forbidden
    elsif request.format.turbo_stream?
      render turbo_stream: helpers.turbo_stream.prepend("notifications", denial_alert(message)), status: :forbidden
    elsif turbo_frame_request?
      render html: helpers.turbo_frame_tag(request.headers["Turbo-Frame"]) { denial_alert(message) },
             status: :forbidden
    elsif request.format.html?
      redirect_to denial_location(reason), alert: message, status: :see_other
    else
      render plain: message, status: :forbidden
    end
  end

  def denial_alert(message)
    helpers.tag.div(class: "container alert_container mt-2", role: "alert") do
      helpers.tag.div(message, class: "alert alert-danger")
    end
  end

  # Back to the referring page on this host, but never to the denied page itself.
  def denial_location(reason)
    return help_path if reason == :awaiting_approval

    back = URI.parse(request.referer.to_s)
    same_host = back.is_a?(URI::HTTP) && back.host == request.host
    safe_path = back.path.present? && !back.path.start_with?("//") && back.path != request.path
    same_host && safe_path ? back.request_uri : root_path
  rescue URI::InvalidURIError
    root_path
  end
end
