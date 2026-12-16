# frozen_string_literal: true

class Oroshi::Address < ApplicationRecord
  DEFAULT_COUNTRY_ID = 392 # Japan (ISO 3166-1 numeric)

  # Associations
  belongs_to :addressable, polymorphic: true

  # Validations
  # empty addresses are allowed

  class << self
    # Carmen country for an integer/string ISO numeric code (392, "392", "004")
    def find_country(country_id)
      return if country_id.blank?

      Carmen::Country.coded(country_id.to_s.rjust(3, "0"))
    end

    # Carmen subregion for an integer column value: 1 => "01" (北海道)
    def find_subregion(country, subregion_id)
      return if country.nil? || subregion_id.blank?

      code = subregion_id.to_s
      code = code.rjust(2, "0") if code.match?(/\A\d+\z/)
      country.subregions.coded(code)
    end

    # Country/subregion columns are integers, so option values are integers too:
    # a "01" option would never match the stored 1 and the form would show the wrong prefecture.
    def country_options
      Carmen::Country.all.map { |c| [ c.name, c.numeric_code.to_i ] }
    end

    def subregion_options(country_id = DEFAULT_COUNTRY_ID)
      country = find_country(country_id) || find_country(DEFAULT_COUNTRY_ID)
      country.subregions.map { |s| [ s.name, subregion_value(s.code) ] }
    end

    def subregion_value(code)
      code.to_s.match?(/\A\d+\z/) ? code.to_i : code
    end
  end

  def country
    self.class.find_country(country_id)
  end

  def subregion
    self.class.find_subregion(country, subregion_id)
  end

  def invoice_line
    # 〒678-0232 兵庫県赤穂市中広1576―11
    "#{subregion}#{city}#{address1} #{address2}".strip
  end
end
