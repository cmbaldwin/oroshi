# frozen_string_literal: true

module Oroshi
  class Configuration
    attr_accessor :time_zone, :locale, :domain

    # When true, the Help Center (/help) can be read without signing in.
    attr_accessor :public_help

    # When false, the engine's view helpers are not added to every host
    # controller. Engine controllers still get them.
    attr_accessor :global_helpers

    # When false, the engine's JavaScript pins stay out of the host's importmap,
    # for hosts that serve the engine's pages with an importmap of their own.
    # Set it in config/application.rb: initializers run too late.
    attr_accessor :host_importmap

    def initialize
      @time_zone = "Asia/Tokyo"
      @locale = :ja
      @domain = "localhost"
      @public_help = false
      @global_helpers = true
      @host_importmap = true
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
