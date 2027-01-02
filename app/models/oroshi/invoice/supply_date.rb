# frozen_string_literal: true

class Oroshi::Invoice::SupplyDate < ApplicationRecord
  # Callbacks
  after_create :refresh_locks
  after_destroy :refresh_locks

  # Associations
  belongs_to :invoice, class_name: "Oroshi::Invoice"
  belongs_to :supply_date, class_name: "Oroshi::SupplyDate"

  def supplies_with_invoice_supplier_organizations
    Oroshi::Supply.of_organizations(invoice.supplier_organization_ids).where(supply_date_id:)
  end

  private

  def refresh_locks
    supplies_with_invoice_supplier_organizations.refresh_locks
  end
end
