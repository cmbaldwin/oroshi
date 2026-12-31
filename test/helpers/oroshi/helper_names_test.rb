# frozen_string_literal: true

require "test_helper"

# Every view gets all helpers at once, so of two methods with one name only one is ever used.
# That is how the order form lost its buyers' costs to the payment form.
class Oroshi::HelperNamesTest < ActiveSupport::TestCase
  test "no two engine helpers define the same method" do
    names = Oroshi::Engine.root.glob("app/helpers/oroshi/**/*_helper.rb").flat_map do |file|
      file.read.scan(/^\s+def (\w+[?!]?)/).flatten.uniq
    end
    assert_empty names.tally.select { |_, count| count > 1 }.keys
  end
end
