# frozen_string_literal: true

module Oroshi
  class Configuration
    attr_accessor :time_zone, :locale, :domain

    # When true, the Help Center (/help) can be read without signing in.
    attr_accessor :public_help

    # Where mail delivery guard alerts go. The guard does nothing while blank.
    attr_accessor :mail_alert_to

    # Reading scanned order sheets with Gemini. The key is a string or a callable; when it is
    # blank, #gemini_api_key falls back to the stored credential, then ENV["GEMINI_API_KEY"].
    attr_writer :gemini_api_key
    attr_accessor :gemini_model, :gemini_fallback_model

    # False hides uploading (e.g. a public demo). Layouts, printing and rules still work.
    attr_accessor :order_sheet_scanning

    # False stops proposing a rule from one corrected sheet and hides earlier proposals.
    # A correction seen on two sheets still switches its rule on.
    attr_accessor :order_sheet_rule_proposals

    def initialize
      @time_zone = "Asia/Tokyo"
      @locale = :ja
      @domain = "localhost"
      @public_help = false
      @mail_alert_to = nil
      @gemini_model = "gemini-flash-latest"
      @gemini_fallback_model = "gemini-3.5-flash-lite"
      @order_sheet_scanning = true
      @order_sheet_rule_proposals = true
    end

    # Never log or print this value.
    def gemini_api_key
      configured = @gemini_api_key.respond_to?(:call) ? @gemini_api_key.call : @gemini_api_key
      configured.presence || stored_gemini_api_key.presence
    end

    # Whether a sheet can be uploaded and read here: switched on, and a key exists.
    def order_sheet_scanning?
      order_sheet_scanning && gemini_api_key.present?
    end

    private

    def stored_gemini_api_key
      ::CredentialProvider.get("gemini", "api_key")
    rescue ActiveRecord::Encryption::Errors::Base # the host has no encryption keys set up
      ENV["GEMINI_API_KEY"]
    end
  end

  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end
