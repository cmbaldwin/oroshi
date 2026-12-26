# frozen_string_literal: true

require "test_helper"

module Oroshi
  class OrderSheetPoliciesTest < ActiveSupport::TestCase
    READS = %i[index? show?].freeze
    WRITES = %i[create? new? update? edit? destroy?].freeze
    MODELS = { OrderSheetLayout => :oroshi_order_sheet_layout, OrderSheetScan => :oroshi_order_sheet_scan,
               OrderSheetRule => :oroshi_order_sheet_rule }.freeze

    MODELS.each do |model, factory|
      { admin: [ true, true ], vip: [ true, true ], employee: [ true, false ],
        supplier: [ false, false ], user: [ false, false ] }.each do |role, (reads, writes)|
        test "#{model.name}: #{role} reads=#{reads} writes=#{writes}" do
          user = create(:user, role: role)
          policy = Pundit.policy!(user, create(factory))
          READS.each { |query| assert_equal reads, policy.public_send(query), query }
          WRITES.each { |query| assert_equal writes, policy.public_send(query), query }
          assert_equal reads ? 1 : 0, Pundit.policy_scope!(user, model).count
        end
      end
    end
  end
end
