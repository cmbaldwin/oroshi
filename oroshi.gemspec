# frozen_string_literal: true

require_relative "lib/oroshi/version"

Gem::Specification.new do |spec|
  spec.name        = "oroshi"
  spec.version     = Oroshi::VERSION
  spec.authors     = [ "Cody Baldwin" ]
  spec.email       = [ "cody@example.com" ]
  spec.homepage    = "https://github.com/cmbaldwin/oroshi"
  spec.summary     = "Wholesale order management system for Rails"
  spec.description = "Oroshi is an opinionated Rails engine for managing wholesale orders, inventory, suppliers, and invoicing with Japanese localization."
  spec.license     = "MIT"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/cmbaldwin/oroshi"
  spec.metadata["changelog_uri"] = "https://github.com/cmbaldwin/oroshi/blob/master/CHANGELOG.md"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "docs/guide/**/*", "MIT-LICENSE", "Rakefile", "README.md"].select { |f| File.file?(f) }.reject do |f|
      # Exclude standalone app routes - engine uses proper config/routes.rb
      f == "config/routes_standalone_app.rb" ||
      f == "config/routes.rb.engine" ||
      f == "config/routes_oroshi_engine.rb" ||
      # The user guide ships with the gem (Help Center at /help); its recording tools and authoring guide do not
      f == "docs/guide/STYLE.md" ||
      f.start_with?("docs/guide/tools/")
    end
  end

  spec.required_ruby_version = ">= 3.3.0"

  # Rails
  spec.add_dependency "rails", "~> 8.1"

  # Solid gems (for background jobs, cache, cable)
  spec.add_dependency "solid_queue", "~> 1.0"
  spec.add_dependency "solid_cache", "~> 1.0"
  spec.add_dependency "solid_cable", ">= 3.0", "< 5"

  # Authentication & Authorization
  spec.add_dependency "devise", ">= 4.9", "< 6"
  spec.add_dependency "pundit", "~> 2.4"

  # Database
  spec.add_dependency "pg", "~> 1.1"

  # Assets & Frontend
  spec.add_dependency "propshaft", "~> 1.0"
  spec.add_dependency "importmap-rails", "~> 2.0"
  spec.add_dependency "turbo-rails", "~> 2.0"
  spec.add_dependency "stimulus-rails", "~> 1.3"
  spec.add_dependency "dartsass-rails", "~> 0.5"
  spec.add_dependency "bootstrap", "~> 5.3"

  # Forms & UI
  spec.add_dependency "will_paginate", "~> 4.0"
  spec.add_dependency "ultimate_turbo_modal", "~> 2.2"

  # Search & Filtering
  spec.add_dependency "ransack", ">= 4.2", "< 7"
  spec.add_dependency "order_query", "~> 0.5"

  # PDF Generation
  spec.add_dependency "typst", ">= 0.15.1.10", "< 0.16" # precompiled native gems, no system binary needed
  spec.add_dependency "combine_pdf", "~> 1.0"

  # User guide / Help Center (GitHub Flavored Markdown; precompiled native gems)
  spec.add_dependency "commonmarker", "~> 3.0"

  # File handling
  spec.add_dependency "file_validators", "~> 3.0"

  # Localization & Data
  spec.add_dependency "carmen", "~> 1.1"
  spec.add_dependency "holiday_jp", "~> 0.8"
  spec.add_dependency "rails-i18n", "~> 8.0"

  # Email
  spec.add_dependency "resend", ">= 0.9", "< 2"

  # Other utilities
  spec.add_dependency "ancestry", ">= 4.3", "< 6"
  spec.add_dependency "httparty", "~> 0.22"
  spec.add_dependency "thruster", "~> 0.1"
end
