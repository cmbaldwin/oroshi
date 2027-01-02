# frozen_string_literal: true

class Oroshi::Invoice::SupplierOrganization < ApplicationRecord
  # Associations
  belongs_to :invoice, class_name: "Oroshi::Invoice"
  belongs_to :supplier_organization, class_name: "Oroshi::SupplierOrganization"

  # Attachments
  has_many_attached :invoices

  # Callbacks
  after_create :refresh_locks
  after_destroy :refresh_locks
  after_destroy :purge_invoices

  private

  def refresh_locks
    dates = Oroshi::Invoice::SupplyDate.where(invoice_id:).select(:supply_date_id)
    Oroshi::Supply.of_organizations(supplier_organization_id).where(supply_date_id: dates).refresh_locks
  end

  def purge_invoices
    invoices.purge
  end
end
