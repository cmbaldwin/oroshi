# frozen_string_literal: true

class Oroshi::OrderSheetScansController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess
  sends_to_ai only: %i[create extract]

  # Stubs; batch 3 replaces them.
  %i[index show new create edit update destroy file plan extract confirm archive unarchive].each do |name|
    define_method(name) { head :no_content }
  end
end
