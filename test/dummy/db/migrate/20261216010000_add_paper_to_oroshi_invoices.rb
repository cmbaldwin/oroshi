# The supplier-invoice paper size (A4/B4) was only a request parameter, so
# reopening or regenerating an invoice fell back to A4.
class AddPaperToOroshiInvoices < ActiveRecord::Migration[8.1]
  def change
    add_column :oroshi_invoices, :paper, :string
  end
end
