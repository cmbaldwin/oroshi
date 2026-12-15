# frozen_string_literal: true

module Oroshi
  class Configuration
    attr_accessor :time_zone, :locale, :domain

    # When true, the Help Center (/help) can be read without signing in.
    attr_accessor :public_help

    def initialize
      @time_zone = "Asia/Tokyo"
      @locale = :ja
      @domain = "localhost"
      @public_help = false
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
