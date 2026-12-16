# frozen_string_literal: true

module Oroshi
  # Help Center helpers. Also mixed into every controller's views (engine.rb) because the navbar
  # "?" button and language links are rendered on every screen, including Devise pages.
  module HelpHelper
    GITHUB_SOURCE = "https://github.com/cmbaldwin/oroshi/blob/master/docs/guide"

    NAV = "layouts.application.navbar"
    SETTINGS = %w[oroshi/dashboard oroshi/supplier_organizations oroshi/suppliers oroshi/supply_reception_times
                  oroshi/supply_types oroshi/supply_type_variations oroshi/buyers oroshi/buyer_categories
                  oroshi/products oroshi/product_variations oroshi/production_zones oroshi/shipping_organizations
                  oroshi/shipping_methods oroshi/shipping_receptacles oroshi/materials oroshi/material_categories
                  oroshi/packagings oroshi/order_categories].freeze

    # "Open this screen" targets: screen (manifest `screens:` value or its controller) → full-page GET
    # route + label key (+ optional visibility check). Screens not listed here get no button.
    OPEN_SCREENS = {
      "users/registrations" => { label: "#{NAV}.profile", path: %i[main_app edit_user_registration_path] },
      "oroshi/onboarding" => { label: "common.messages.setup", path: %i[oroshi onboarding_index_path] },
      "oroshi/quick_look" => { label: "#{NAV}.quick_look", path: %i[oroshi quick_look_path],
                               if: ->(user) { Oroshi::OrderPolicy.new(user, Oroshi::Order).index? } },
      "oroshi/supply_dates" => { label: "#{NAV}.supplies", path: %i[oroshi supplies_path] },
      "oroshi/supplies" => { label: "#{NAV}.supplies", path: %i[oroshi supplies_path] },
      "oroshi/invoices" => { label: "#{NAV}.supplies", path: %i[oroshi supplies_path] },
      "oroshi/orders#search" => { label: "#{NAV}.order_search", path: %i[oroshi search_orders_path] },
      "oroshi/orders" => { label: "#{NAV}.orders", path: %i[oroshi orders_path] },
      "oroshi/payment_receipts" => { label: "#{NAV}.payments", path: %i[oroshi payment_receipts_path],
                                     if: ->(user) { user.admin? || user.vip? } },
      "oroshi/payment_receipt_adjustment_types" => { label: "#{NAV}.payments", path: %i[oroshi payment_receipts_path],
                                                     if: ->(user) { user.admin? || user.vip? } }
    }.merge(SETTINGS.index_with { { label: "#{NAV}.supply_settings", path: %i[oroshi root_path] } }).freeze

    # ?locale= is carried only when the UI is not in the default locale.
    def help_locale_params
      I18n.locale == I18n.default_locale ? {} : { locale: I18n.locale }
    end

    def help_url_for(slug, anchor = nil)
      options = help_locale_params.merge(anchor: anchor.presence).compact
      slug.to_s == "index" ? oroshi.help_path(options) : oroshi.help_page_path(slug, options)
    end

    # Rewrites guide links/media for this request (mount path + locale), see Oroshi::Guide::Linker.
    def help_linker
      @help_linker ||= Oroshi::Guide::Linker.new(
        page_url: ->(slug, anchor) { help_url_for(slug, anchor) },
        asset_url: ->(logical_path) { asset_path(logical_path) },
        cache_key: "#{oroshi.help_path}|#{I18n.locale}"
      )
    end

    # Guide page for the screen being rendered (navbar "?" button); the help home when none.
    def help_url_for_screen
      slug = Oroshi::Guide.slug_for_screen(controller_path, action_name)
      slug && Oroshi::Guide.available?(slug) ? help_url_for(slug) : help_url_for("index")
    rescue StandardError => e
      Rails.logger.warn("[Oroshi::Guide] help link for #{controller_path}##{action_name}: #{e.message}")
      oroshi.help_path
    end

    def help_visible?
      Oroshi.configuration.public_help || (respond_to?(:user_signed_in?) && user_signed_in?)
    end

    # The current page in another UI language (falls back to the engine root for non-GET requests).
    def current_url_with_locale(locale)
      return oroshi.root_path(locale: locale) unless request.get? || request.head?

      path = request.path.sub(%r{\A/+}, "/")
      "#{path}?#{request.query_parameters.merge('locale' => locale.to_s).to_query}"
    end

    def help_page_title(entry)
      Oroshi::Guide.page(entry.slug, I18n.locale)&.title if Oroshi::Guide.available?(entry.slug)
    end

    # [[label, path], ...] for the page's screens that map to a full-page route the user may open.
    def help_open_screen_links(page)
      return [] unless respond_to?(:user_signed_in?) && user_signed_in?

      page.screens.filter_map do |screen|
        target = OPEN_SCREENS[screen] || OPEN_SCREENS[screen.split("#").first] or next
        next if target[:if] && !target[:if].call(current_user)

        proxy, route = target[:path]
        [ t(target[:label]), send(proxy).public_send(route) ]
      rescue NoMethodError, ActionController::UrlGenerationError
        nil
      end.uniq(&:last)
    end

    def help_source_url(page) = "#{GITHUB_SOURCE}/#{page.source}"

    def help_language_name(locale) = t("oroshi.help.language.#{locale}")
  end
end
