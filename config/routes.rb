# frozen_string_literal: true

# =============================================================================
# OROSHI ENGINE ROUTES
# =============================================================================
#
# CRITICAL: This file uses Oroshi::Engine.routes.draw, NOT Rails.application.routes.draw
# Using Rails.application.routes.draw in an engine causes route conflicts and breaks
# asset loading. This is the SINGLE ROUTE FILE PATTERN standard for Rails engines.
#
# These routes are automatically loaded by Rails when Oroshi is mounted
# in a parent application. Parent apps mount the engine with:
#
#   mount Oroshi::Engine, at: "/oroshi"
#
# Route helpers within the engine use the `oroshi.` prefix in parent apps
# and work without prefix inside the engine views/controllers.
#
# IMPORTANT: Parent applications are responsible for:
# 1. Setting up Devise: `devise_for :users` in their routes.rb
# 2. Mounting the engine: `mount Oroshi::Engine, at: "/oroshi"`
# 3. Providing a User model with Devise authentication
# 4. Defining a root route (required if engine uses main_app.root_path)
#
# For standalone development/testing, use test/dummy/config/routes.rb
# which provides the necessary Devise routes and engine mounting.
#
# See CLAUDE.md "Engine Isolation & Routing" for detailed documentation.
#
Oroshi::Engine.routes.draw do
  root to: "dashboard#index"

  # Legal pages
  get "privacy_policy", to: "legal#privacy_policy", as: :privacy_policy
  get "terms_of_service", to: "legal#terms_of_service", as: :terms_of_service

  # Help Center: the user guide (docs/guide) rendered in the app
  get "help", to: "help#index", as: :help
  get "help/search", to: "help#search", as: :help_search
  get "help/:slug", to: "help#show", as: :help_page, constraints: { slug: /[a-z0-9-]+/ }

  # Onboarding wizard
  resources :onboarding, only: [ :index, :show, :update ] do
    member do
      post :skip
      post :resume
    end
    collection do
      post :dismiss_checklist
    end
  end

  # 概況 overview (today's orders, shipping, supply, revenue)
  get "quick_look", to: "quick_look#index", as: :quick_look

  namespace :dashboard do
    %w[home suppliers_organizations supply_types
       shipping buyers materials products stats company].each do |tab|
      get tab
    end
    get "subregions"
    post "company_settings"
  end

  resources :supply_reception_times, except: %i[destroy show]

  resources :order_categories, except: %i[show]

  resources :supplier_organizations, except: %i[show destroy] do
    get "load", on: :collection
    get "load", on: :member
    resources :suppliers, only: %i[new index]
  end

  resources :suppliers, except: %i[destroy show]

  resources :supply_types, except: %i[destroy show] do
    get "load", on: :collection
    get "load", on: :member
    resources :supply_type_variations, only: %i[new index]
  end

  resources :supply_type_variations, except: %i[destroy show] do
    patch "update_positions", on: :collection
  end

  resources :supply_dates, param: :date, except: :destroy do
    post "entry/:supplier_organization_id/:supply_reception_time_id",
         on: :member, to: "supply_dates#entry", as: :entry
    get "checklist/:subregion_ids/:supply_reception_time_ids",
        on: :member, to: "supply_dates#checklist", as: :checklist
    get "supply_invoice_actions", on: :collection
    get "supply_price_actions", on: :collection
    post "set_supply_prices", on: :collection
  end

  resources :supplies, except: %i[new destroy]
  get "supplies/entry", to: "supplies#new", as: :supply_entry

  get "invoices/preview", as: :w, to: "invoices#preview"
  resources :invoices do
    get :send_mail_now, on: :member
    get :mail_notification_preview, on: :member
  end

  resources :shipping_organizations, except: :destroy do
    get "load", on: :collection
    get "load", on: :member
    resources :shipping_methods, only: %i[new index]
  end

  resources :shipping_methods, except: %i[destroy show]

  resources :buyer_categories, except: %i[show]

  resources :buyers, except: %i[destroy show] do
    get "orders/:date", on: :member, to: "buyers#bundlable_orders", as: :bundlable_orders
    get "outstanding_payment_orders", on: :member, to: "buyers#outstanding_payment_orders",
                                      as: :outstanding_payment_orders
  end

  resources :shipping_receptacles, except: %i[destroy show] do
    get "image", on: :member
    get "estimate_per_box_quantity/:product_variation_id",
        to: "shipping_receptacles#estimate_per_box_quantity",
        on: :member
  end

  resources :packagings, except: %i[destroy show] do
    get "image", on: :member
    get "images", on: :collection
  end

  resources :material_categories, except: %i[destroy show] do
    resources :materials, only: %i[index]
  end

  resources :materials, except: %i[destroy show] do
    get "image", on: :member
    get "images", on: :collection
  end

  resources :products, except: %i[destroy] do
    get "load", on: :collection
    get "load", on: :member
    resources :product_variations, only: %i[new index]
    get "material_cost/:shipping_receptacle_id/:item_quantity/:receptacle_quantity/:freight_quantity",
        on: :member,
        to: "products#material_cost"
    patch "update_positions", on: :collection
  end

  resources :product_variations, except: %i[destroy] do
    get "load", on: :collection
    get "load", on: :member
    get "image", on: :member
    get "cost", on: :member
  end

  resources :production_zones, except: %i[destroy show]

  get "orders/calendar", to: "orders#calendar", as: :orders_calendar
  get "orders/calendar/orders", to: "orders#calendar_orders", as: :calendar_orders
  get "orders/search", to: "orders#search", as: :search_orders
  # Full-page order entry; must precede "orders(/:date)/new" (the dated modal)
  get "orders/new", to: "orders#new_entry", as: :new_order_entry
  get "orders(/:date)", to: "orders#index", as: :orders, constraints: { date: /\d{4}-\d{1,2}-\d{1,2}/ }
  get "orders(/:date)/new", to: "orders#new", as: :new_order
  post "orders/from_template/:template_id", to: "orders#new_order_from_template", as: :new_order_from_template
  delete "orders/templates/:template_id", to: "orders#destroy_template", as: :delete_template
  patch "orders/:id/quantity_update", to: "orders#quantity_update", as: :quantity_update_order
  patch "orders/:id/price_update", to: "orders#price_update", as: :price_update_order

  scope "orders/:date", as: :orders do
    %w[orders templates supply_usage production shipping sales revenue].each do |route|
      get "/#{route}", to: "orders##{route}", as: route.to_sym
    end

    # Shipping view document generators
    get "/shipping_chart", to: "orders#shipping_chart", as: :order_shipping_chart
    get "/shipping_list", to: "orders#shipping_list", as: :order_shipping_list
    get "/shipping_slips", to: "orders#shipping_slips", as: :order_shipping_slips

    # Typst PDF / CSV exports of the other dashboard tabs (Oroshi::Documents::Dashboard::TYPES)
    get "/documents/:document_type", to: "orders#dashboard_document", as: :order_dashboard_document,
                                     defaults: { format: :pdf }, constraints: { document_type: /[a-z_]+/ }

    # Supply Usage view sub-frames
    get "/supply_volumes", to: "orders#supply_volumes", as: :order_supply_volumes
    get "/product_inventories", to: "orders#product_inventories", as: :order_product_inventories
    get "/production_view/:production_view", to: "orders#production_view", as: :order_production_view

    # Sales view sub-frame
    get "/buyer_sales/:buyer_id", to: "orders#buyer_sales", as: :buyer_sales
  end

  resources :orders, except: %i[index new show] do
    get "show", to: "orders#show", as: :show
  end

  # Order sheets (注文票): layouts, scans, rules
  get "order_sheets", to: "order_sheets#index", as: :order_sheets
  scope path: "order_sheets" do
    resources :order_sheet_layouts, path: "layouts" do
      member do
        get :print
        post :publish
        post :copy
        post :archive
        post :unarchive
      end
      post :build_default, on: :collection
    end
    resources :order_sheet_rules, path: "rules", except: :show do
      post :toggle, on: :member
      collection do
        post :chat
        post :apply
        delete :clear_chat
      end
    end
    resources :order_sheet_scans, path: "scans" do
      member do
        get :file
        get :plan
        post :extract
        post :confirm
        post :archive
        post :unarchive
      end
      resources :order_sheet_scan_items, path: "items", only: %i[new create edit update destroy] do
        post :revert, on: :member
      end
    end
  end

  resources :product_inventories, except: %i[destroy] do
    resources :production_requests, only: %i[index]
  end

  resources :production_requests, except: %i[index] do
    get "convert/:date(/:product_id)", on: :collection, to: "production_requests#convert", as: :convert
  end

  resources :payment_receipt_adjustment_types, except: %i[destroy show]
  %w[quick_entry single_entry search buyer_outstanding_list].each do |action|
    get "payment_receipts/#{action}", to: "payment_receipts##{action}", as: "payment_receipts_#{action}"
  end
  get "payment_receipts/buyer/:buyer_id", to: "payment_receipts#buyer_outstanding",
                                          as: "payment_receipts_buyer_outstanding"
  resources :payment_receipts
end
