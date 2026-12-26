# frozen_string_literal: true

class Oroshi::OrderSheetLayoutsController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess

  # Stubs; batch 1 replaces them.
  %i[index show new create edit update destroy print publish copy archive unarchive build_default].each do |name|
    define_method(name) { head :no_content }
  end

  private

  def order_sheet_model = Oroshi::OrderSheetLayout
end
