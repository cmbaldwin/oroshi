# frozen_string_literal: true

require "webmock/minitest"

module OrderSheetReadingHelpers
  KEY = "test-secret-key"
  MODEL_URL = %r{generativelanguage\.googleapis\.com/v1beta/models/}

  def use_gemini_key
    Oroshi.configure { |c| c.gemini_api_key = KEY }
  end

  def reply_body(items, finish: "STOP", **top)
    { candidates: [ { finishReason: finish, content: { parts: [ { text: { items: items, **top }.to_json } ] } } ],
      usageMetadata: { totalTokenCount: 12 } }.to_json
  end

  def stub_reading(items = [ written_row ], **top)
    stub_request(:post, MODEL_URL).to_return(status: 200, body: reply_body(items, **top))
  end

  def written_row(**attributes)
    { cell: "2:1", section_key: "s_test1", buyer_label: "卸先A", quantity: 3, raw_handwriting: "3",
      confidence: 0.97, needs_review: false }.merge(attributes)
  end
end
