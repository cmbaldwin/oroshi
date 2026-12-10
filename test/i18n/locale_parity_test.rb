# frozen_string_literal: true

require "test_helper"

# Every key the engine ships must exist in both supported locales, and the two
# translations of a key must take the same interpolation variables.
class I18nLocaleParityTest < ActiveSupport::TestCase
  LOCALES = %i[ja en].freeze
  LOCALE_FILES = Dir[Oroshi::Engine.root.join("config/locales/**/*.yml")].sort.freeze

  def self.flatten(hash, prefix = nil, out = {})
    hash.each do |key, value|
      full = prefix ? "#{prefix}.#{key}" : key.to_s
      plural = value.is_a?(Hash) && value.keys.map(&:to_s).include?("other") && value.values.none?(Hash)
      value.is_a?(Hash) && !plural ? flatten(value, full, out) : out[full] = value
    end
    out
  end

  # locale => { key => value } for keys defined in the engine's own locale files
  def self.engine_keys
    @engine_keys ||= LOCALE_FILES.each_with_object(Hash.new { |h, k| h[k] = {} }) do |file, acc|
      (YAML.load_file(file, aliases: true) || {}).each do |locale, tree|
        acc[locale.to_sym].merge!(flatten(tree)) if LOCALES.include?(locale.to_sym) && tree.is_a?(Hash)
      end
    end
  end

  def self.interpolations(value)
    strings = value.is_a?(Hash) ? [ value["other"] || value[:other] ] : [ value ]
    strings.grep(String).flat_map { |s| s.scan(/%\{(\w+)\}/).flatten }.to_set - %w[count]
  end

  test "every locale file parses and has a supported locale root" do
    LOCALE_FILES.each do |file|
      data = YAML.load_file(file, aliases: true)
      assert_kind_of Hash, data, "#{file} is not a YAML mapping"
      assert (data.keys.map(&:to_sym) - LOCALES).empty?, "#{file} has unexpected root(s): #{data.keys}"
    end
  end

  LOCALES.each do |from|
    (LOCALES - [ from ]).each do |to|
      test "every #{from} key has a #{to} translation" do
        missing = self.class.engine_keys[from].keys.reject { |key| I18n.exists?(key, locale: to) }
        assert_empty missing, "#{missing.size} #{from} key(s) missing in #{to}:\n  #{missing.first(50).join("\n  ")}"
      end
    end
  end

  test "interpolation variables match between ja and en" do
    ja = self.class.engine_keys[:ja]
    mismatches = self.class.engine_keys[:en].filter_map do |key, en_value|
      next unless ja.key?(key)
      en_vars = self.class.interpolations(en_value)
      ja_vars = self.class.interpolations(ja[key])
      "#{key}: ja=#{ja_vars.to_a} en=#{en_vars.to_a}" unless en_vars == ja_vars
    end
    assert_empty mismatches, "Interpolation mismatches:\n  #{mismatches.join("\n  ")}"
  end

  # Statically referenced keys (t("a.b"), t(".relative") in views) must resolve in both locales.
  test "keys referenced in app code exist in ja and en" do
    root = Oroshi::Engine.root
    views = root.join("app/views").to_s + "/"
    missing = []
    Dir[root.join("app/**/*.{rb,erb,jbuilder}")].each do |file|
      File.read(file).scan(/(?<![\w.])(?:t|I18n\.t|translate|I18n\.translate)\(?\s*["']([.\w]+)["']/).flatten.each do |key|
        if key.start_with?(".")
          next unless file.start_with?(views)

          scope = file.delete_prefix(views).sub(/\..*\z/, "").split("/").map { |part| part.delete_prefix("_") }
          key = scope.join(".") + key
        end
        LOCALES.each do |locale|
          missing << "#{locale} #{key} (#{file.delete_prefix(root.to_s + '/')})" unless I18n.exists?(key, locale: locale)
        end
      end
    end
    assert_empty missing.uniq, "Referenced keys missing:\n  #{missing.uniq.join("\n  ")}"
  end
end
