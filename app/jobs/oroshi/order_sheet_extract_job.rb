# frozen_string_literal: true

# Reads a scanned sheet in the background. The token makes an older job, or a second
# copy of this one, do nothing. Start it with Oroshi::OrderSheetScan#request_extraction!.
class Oroshi::OrderSheetExtractJob < ApplicationJob
  queue_as :default

  # 3 tries, 15 s then 60 s apart.
  retry_on Oroshi::OrderSheets::GeminiClient::Retryable, attempts: 3, wait: ->(tries) { 15 * (tries**2) } do |job, error|
    job.give_up(error.code)
  end

  def perform(scan_id, token)
    claimed = Oroshi::OrderSheetScan.where(id: scan_id, extraction_token: token, status: "pending")
                                    .update_all(status: "processing", extraction_started_at: Time.current,
                                                updated_at: Time.current)
    return unless claimed == 1

    scan = Oroshi::OrderSheetScan.find(scan_id)
    begin
      Oroshi::OrderSheets::Extract.call(scan, token)
    rescue Oroshi::OrderSheets::GeminiClient::Retryable => error
      log(error)
      move(scan_id, token, status: "pending") # so that the retry can claim it
      raise
    rescue Oroshi::OrderSheets::GeminiClient::Error => error
      log(error)
      give_up(error.code)
    rescue StandardError
      give_up("unexpected")
      raise
    ensure
      refresh(scan)
    end
  end

  def give_up(code)
    scan_id, token = arguments
    return unless move(scan_id, token, status: "failed", error_code: code)

    refresh(Oroshi::OrderSheetScan.find(scan_id))
  end

  private

  def move(scan_id, token, **attributes)
    Oroshi::OrderSheetScan.where(id: scan_id, extraction_token: token, status: %w[pending processing])
                          .update_all(updated_at: Time.current, **attributes) == 1
  end

  # Code, status and model only: never a response body, handwriting or the key.
  def log(error)
    Rails.logger.warn("[order_sheets] scan #{arguments.first} code=#{error.code} status=#{error.status} model=#{error.model}")
  end

  # A cable problem must not fail a read.
  def refresh(scan)
    Turbo::StreamsChannel.broadcast_refresh_to(scan)
  rescue StandardError => error
    Rails.logger.warn("[order_sheets] refresh failed: #{error.class}")
  end
end
