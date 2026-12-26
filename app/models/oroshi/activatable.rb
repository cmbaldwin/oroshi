# frozen_string_literal: true

module Oroshi::Activatable
  extend ActiveSupport::Concern

  included do
    # Several tables have no database default, and the "new" forms have no switch.
    attribute :active, :boolean, default: true

    validates :active, inclusion: { in: [ true, false ] }
    scope :active, -> { where(active: true) }
    scope :inactive, -> { where(active: false) }
  end
end
