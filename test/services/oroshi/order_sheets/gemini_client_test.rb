# frozen_string_literal: true

require "test_helper"
require_relative "../../../support/order_sheet_reading_helpers"

class Oroshi::OrderSheets::GeminiClientTest < ActiveSupport::TestCase
  include OrderSheetReadingHelpers

  Client = Oroshi::OrderSheets::GeminiClient

  setup do
    @client = Client.new(api_key: KEY, model: "main-model", fallback_model: "spare-model")
  end

  def call = @client.call(prompt: "read", data: "bytes", mime_type: "image/png", schema: Oroshi::OrderSheets::Prompt::SCHEMA)

  def url(model) = "https://generativelanguage.googleapis.com/v1beta/models/#{model}:generateContent"

  def assert_fails(code, klass = Client::Error)
    error = assert_raises(Client::Error) { call }
    assert_equal [ code, klass ], [ error.code, error.class ]
    assert_nil error.cause
    assert_not_includes error.message, KEY
    error
  end

  test "sends the prompt and file with the key in a header" do
    stub = stub_request(:post, url("main-model")).with do |request|
      body = JSON.parse(request.body)
      parts = body["contents"][0]["parts"]
      config = body["generationConfig"]
      request.headers["X-Goog-Api-Key"] == KEY && !request.uri.to_s.include?(KEY) &&
        parts[0] == { "text" => "read" } &&
        parts[1]["inline_data"] == { "mime_type" => "image/png", "data" => Base64.strict_encode64("bytes") } &&
        config.values_at("temperature", "responseMimeType", "thinkingConfig") ==
          [ 0, "application/json", { "thinkingLevel" => "LOW" } ] &&
        config.dig("responseSchema", "properties", "items", "type") == "ARRAY"
    end.to_return(status: 200, body: reply_body([ written_row ]))

    response = call
    assert_requested stub
    assert_equal [ "main-model", 3 ], [ response.model, response.json["items"][0]["quantity"] ]
    assert_equal({ "totalTokenCount" => 12 }, response.usage)
    assert_not_includes @client.inspect, KEY
  end

  test "without a file only the prompt is sent" do
    stub_request(:post, url("main-model")).to_return(status: 200, body: reply_body([]))
    @client.call(prompt: "talk", schema: { type: "OBJECT" })
    assert_requested(:post, url("main-model")) do |request|
      JSON.parse(request.body)["contents"][0]["parts"] == [ { "text" => "talk" } ]
    end
  end

  test "a missing model is tried once more with the fallback" do
    stub_request(:post, url("main-model")).to_return(status: 404)
    stub_request(:post, url("spare-model")).to_return(status: 200, body: reply_body([]))
    assert_equal "spare-model", call.model

    stub_request(:post, url("spare-model")).to_return(status: 404)
    assert_fails "rejected"
  end

  test "a 400 about thinking is tried once without it" do
    stub_request(:post, url("main-model"))
      .to_return({ status: 400, body: "thinkingLevel is not supported" }, { status: 200, body: reply_body([]) })
    call
    assert_requested(:post, url("main-model"), times: 2)
    assert_requested(:post, url("main-model"), times: 1) { |r| !r.body.include?("thinkingConfig") }
  end

  test "permanent HTTP errors" do
    [ [ 400, "API_KEY_INVALID", "invalid_key" ], [ 401, "", "invalid_key" ], [ 403, "", "invalid_key" ],
      [ 400, "bad field #{KEY}", "rejected" ], [ 413, "", "rejected" ] ].each do |status, body, code|
      stub_request(:post, url("main-model")).to_return(status: status, body: body)
      assert_equal status, assert_fails(code).status
    end
  end

  test "passing errors can be retried" do
    { 429 => "rate_limited", 500 => "unavailable", 503 => "unavailable" }.each do |status, code|
      stub_request(:post, url("main-model")).to_return(status: status)
      assert_fails code, Client::Retryable
    end
    { Net::OpenTimeout => "timeout", Net::ReadTimeout => "timeout", Errno::ECONNRESET => "network",
      SocketError => "network", EOFError => "network" }.each do |exception, code|
      stub_request(:post, url("main-model")).to_raise(exception)
      assert_fails code, Client::Retryable
    end
  end

  test "blocked, truncated and unreadable replies" do
    { { promptFeedback: { blockReason: "SAFETY" } }.to_json => "blocked",
      reply_body([], finish: "SAFETY") => "blocked",
      reply_body([], finish: "MAX_TOKENS") => "truncated",
      { candidates: [ { content: { parts: [ { text: "卸先A 3" } ] } } ] }.to_json => "bad_response",
      "<html>" => "bad_response", "[]" => "bad_response" }.each do |body, code|
      stub_request(:post, url("main-model")).to_return(status: 200, body: body)
      assert_not_includes assert_fails(code).message, "卸先A"
    end
  end

  test "no key, no request" do
    @client = Client.new(api_key: nil, model: "main-model", fallback_model: nil)
    assert_fails "not_configured"
    assert_not_requested :post, MODEL_URL
  end

  test "a text-only request gives up sooner than reading a sheet" do
    waits = []
    stub_request(:post, /generativelanguage/).to_return(
      body: { candidates: [ { content: { parts: [ { text: "{}" } ] } } ] }.to_json
    )
    client = Oroshi::OrderSheets::GeminiClient.new(api_key: "k", model: "m", fallback_model: nil)
    client.call(prompt: "hi", schema: {})
    waits << client.instance_variable_get(:@read_timeout)
    client.call(prompt: "hi", schema: {}, data: "x", mime_type: "image/png")
    waits << client.instance_variable_get(:@read_timeout)
    assert_equal [ 45, 180 ], waits
  end
end
