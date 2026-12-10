# frozen_string_literal: true

# Turbo renders broadcast partials with the host app's ApplicationController,
# whose views lack the engine's route helpers (e.g. `supply_path` from
# `form_with model:`). Pre-render partials with the engine's controller instead.
module Oroshi
  module EngineBroadcastRendering
    private

    def broadcast_rendering_with_defaults(options)
      opts = super
      return opts unless opts[:partial] && !opts[:html]

      opts.merge(html: Oroshi::ApplicationController.render(
        partial: opts.delete(:partial), locals: opts.delete(:locals), formats: [ :html ]
      ))
    end
  end
end
