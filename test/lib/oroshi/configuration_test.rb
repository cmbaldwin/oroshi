# frozen_string_literal: true

require "test_helper"

class Oroshi::ConfigurationTest < ActiveSupport::TestCase
  setup do
    @config = Oroshi::Configuration.new
    @env = ENV.delete("GEMINI_API_KEY")
  end

  teardown { ENV["GEMINI_API_KEY"] = @env }

  test "proposed order sheet rules are on by default" do
    assert @config.order_sheet_rule_proposals
  end

  test "gemini key: configuration, then stored credential, then ENV" do
    assert_nil @config.gemini_api_key

    ENV["GEMINI_API_KEY"] = "from-env"
    assert_equal "from-env", @config.gemini_api_key

    CredentialProvider.stubs(:get).with("gemini", "api_key").returns("from-credential")
    assert_equal "from-credential", @config.gemini_api_key

    @config.gemini_api_key = -> { "from-callable" }
    assert_equal "from-callable", @config.gemini_api_key
    @config.gemini_api_key = "from-string"
    assert_equal "from-string", @config.gemini_api_key

    @config.gemini_api_key = -> { nil }
    assert_equal "from-credential", @config.gemini_api_key
  end

  test "gemini key falls back to ENV when credentials cannot be decrypted" do
    ENV["GEMINI_API_KEY"] = "from-env"
    CredentialProvider.stubs(:get).raises(ActiveRecord::Encryption::Errors::Configuration)
    assert_equal "from-env", @config.gemini_api_key
  end

  test "scanning needs the switch and a key" do
    assert_not @config.order_sheet_scanning?
    @config.gemini_api_key = "key"
    assert @config.order_sheet_scanning?
    @config.order_sheet_scanning = false
    assert_not @config.order_sheet_scanning?
  end
end
