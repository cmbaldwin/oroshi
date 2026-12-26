# frozen_string_literal: true

require "httparty"

# The only class that knows the Gemini API (generateContent). A prompt, and optionally one
# file, in; parsed JSON out. Errors carry a code and an HTTP status, never the key or any body text.
class Oroshi::OrderSheets::GeminiClient
  ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models"
  BLOCKED_REASONS = %w[SAFETY RECITATION BLOCKLIST PROHIBITED_CONTENT SPII IMAGE_SAFETY LANGUAGE].freeze
  NETWORK_ERRORS = [ SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError ].freeze

  class Error < StandardError
    attr_reader :code, :status, :model

    def initialize(code, status: nil, model: nil)
      @code = code.to_s
      @status = status
      @model = model
      super([ @code, status, model ].compact.join(" "))
    end
  end

  # Worth trying again later.
  class Retryable < Error; end

  Response = Struct.new(:json, :model, :usage)

  def initialize(api_key: Oroshi.configuration.gemini_api_key,
                 model: Oroshi.configuration.gemini_model,
                 fallback_model: Oroshi.configuration.gemini_fallback_model)
    @api_key = api_key
    @model = model
    @fallback_model = fallback_model
  end

  def call(prompt:, schema:, data: nil, mime_type: nil)
    raise Error.new(:not_configured) if @api_key.blank?

    # A sheet is read in a background job; a text request holds a web request open.
    @read_timeout = data ? 180 : 45
    body = request_body(prompt, data, mime_type, schema)
    model = @model
    reply = post(model, body)

    if reply.code == 404 && @fallback_model.present? && @fallback_model != model
      model = @fallback_model
      reply = post(model, body)
    end
    if reply.code == 400 && reply.body.to_s.match?(/thinking/i)
      body[:generationConfig].delete(:thinkingConfig)
      reply = post(model, body)
    end

    raise error_for(reply, model) unless reply.code == 200

    parse(reply.body.to_s, model)
  end

  # Never show the key, e.g. in a console or an error report.
  def inspect = "#<#{self.class.name} model=#{@model}>"

  private

  def request_body(prompt, data, mime_type, schema)
    parts = [ { text: prompt } ]
    parts << { inline_data: { mime_type: mime_type, data: Base64.strict_encode64(data) } } if data
    { contents: [ { role: "user", parts: parts } ],
      generationConfig: { temperature: 0, responseMimeType: "application/json", responseSchema: schema,
                          thinkingConfig: { thinkingLevel: "LOW" } } }
  end

  def post(model, body)
    HTTParty.post("#{ENDPOINT}/#{model}:generateContent",
                  headers: { "Content-Type" => "application/json", "x-goog-api-key" => @api_key },
                  body: body.to_json, open_timeout: 10, read_timeout: @read_timeout, write_timeout: 60,
                  format: :plain, follow_redirects: false)
  rescue Timeout::Error # open, read and write timeouts
    raise Retryable.new(:timeout, model: model), cause: nil
  rescue *NETWORK_ERRORS
    raise Retryable.new(:network, model: model), cause: nil
  end

  def error_for(reply, model)
    status = reply.code
    return Retryable.new(:rate_limited, status: status, model: model) if status == 429
    return Retryable.new(:unavailable, status: status, model: model) if status >= 500

    bad_key = [ 401, 403 ].include?(status) || (status == 400 && reply.body.to_s.match?(/API_KEY_INVALID|API key/i))
    Error.new(bad_key ? :invalid_key : :rejected, status: status, model: model)
  end

  def parse(body, model)
    payload = json_object(body, model)
    fail_with = ->(code) { raise Error.new(code, status: 200, model: model) }
    fail_with.call(:blocked) if payload.dig("promptFeedback", "blockReason")

    candidate = Array(payload["candidates"]).first.to_h
    reason = candidate["finishReason"]
    fail_with.call(:truncated) if reason == "MAX_TOKENS"
    fail_with.call(:blocked) if BLOCKED_REASONS.include?(reason)

    text = Array(candidate.dig("content", "parts")).filter_map { |part| part["text"] unless part["thought"] }.join
    Response.new(json_object(text, model), model, payload["usageMetadata"].to_h)
  end

  # The parser's own message quotes the text, so it must not travel with our error.
  def json_object(text, model)
    value = JSON.parse(text)
    return value if value.is_a?(Hash)

    raise Error.new(:bad_response, status: 200, model: model)
  rescue JSON::ParserError
    raise Error.new(:bad_response, status: 200, model: model), cause: nil
  end
end
