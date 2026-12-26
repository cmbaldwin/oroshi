# frozen_string_literal: true

module Oroshi
  class Configuration
    attr_accessor :time_zone, :locale, :domain

    # When true, the Help Center (/help) can be read without signing in.
    attr_accessor :public_help

    # Where mail delivery guard alerts go. The guard does nothing while blank.
    attr_accessor :mail_alert_to

    def initialize
      @time_zone = "Asia/Tokyo"
      @locale = :ja
      @domain = "localhost"
      @public_help = false
      @mail_alert_to = nil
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
