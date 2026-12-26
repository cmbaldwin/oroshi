# frozen_string_literal: true

# Learns from the latest confirmed sheets. Started after a confirm, whose orders are
# saved by then; trouble here is logged by class, since a message could hold customer data.
class Oroshi::OrderSheetLearnJob < ApplicationJob
  queue_as :default

  def perform
    Oroshi::OrderSheets::RuleLearner.call
  rescue StandardError => error
    Rails.logger.error("[order_sheets] learning failed: #{error.class}")
  end
end
