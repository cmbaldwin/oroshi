# frozen_string_literal: true

module Oroshi
  # Same roles as orders: admin and vip write, employee reads, everyone else nothing.
  class OrderSheetLayoutPolicy < OrderPolicy
  end
end
