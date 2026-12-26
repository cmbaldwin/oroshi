# frozen_string_literal: true

class Oroshi::OrderSheetRulesController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess

  # Stubs; batch 4 replaces them.
  %i[index new create edit update destroy toggle].each do |name|
    define_method(name) { head :no_content }
  end

  private

  def order_sheet_model = Oroshi::OrderSheetRule
end
