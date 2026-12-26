# frozen_string_literal: true

module Oroshi
  # Same roles as orders (admin and vip write, employee reads, everyone else nothing).
  # Also covers the hub and the rows of a scan.
  class OrderSheetScanPolicy < OrderPolicy
  end
end
