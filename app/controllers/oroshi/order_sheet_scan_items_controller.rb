# frozen_string_literal: true

# Rows of one scan; always load them through the scan (scan.items.find).
class Oroshi::OrderSheetScanItemsController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess

  # Stubs; batch 3 replaces them.
  %i[new create edit update destroy revert].each do |name|
    define_method(name) { head :no_content }
  end
end
