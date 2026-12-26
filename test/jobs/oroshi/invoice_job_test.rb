# frozen_string_literal: true

require "test_helper"

class Oroshi::InvoiceJobTest < ActiveJob::TestCase
  setup do
    @message = create(:message)
  end

  test "finds invoice and message and updates message on completion" do
    supplier_org = stub(id: 1, entity_name: "Test Supplier")
    invoices_attachment = stub
    invoice_record = stub(id: 1)
    invoice_record.stubs(:save!).returns(true)
    oroshi_invoice = stub(render: "PDF content")

    join = stub(
      supplier_organization: supplier_org,
      invoices: invoices_attachment
    )
    join.stubs(:transaction).yields
    join.stubs(:update!)
    join.stubs(:completed=)

    invoice = stub(
      id: 1,
      start_date: Date.new(2025, 10, 1),
      end_date: Date.new(2025, 10, 31),
      invoice_layout: "standard",
      invoice_date: Date.new(2025, 10, 31),
      invoice_supplier_organizations: [ join ]
    )

    invoices_attachment.stubs(:purge)
    invoices_attachment.stubs(:attach).returns([ invoice_record ])

    invoice.stubs(:paper).returns(nil)
    Oroshi::Invoice.stubs(:find).with(1).returns(invoice)
    Oroshi::Documents::Invoice.stubs(:new).returns(oroshi_invoice)

    Oroshi::InvoiceJob.perform_now(1, @message.id)

    @message.reload
    assert_equal true, @message.state
    assert_equal "供給料仕切り書作成完了", @message.message
  end

  test "processes invoice_supplier_organizations" do
    supplier_org = stub(id: 1, entity_name: "Test Supplier")
    invoices_attachment = stub
    invoice_record = stub(id: 1)
    invoice_record.stubs(:save!).returns(true)
    oroshi_invoice = stub(render: "PDF content")

    join = stub(
      supplier_organization: supplier_org,
      invoices: invoices_attachment
    )
    join.stubs(:transaction).yields
    join.stubs(:update!)
    join.stubs(:completed=)

    invoice = stub(
      id: 1,
      start_date: Date.new(2025, 10, 1),
      end_date: Date.new(2025, 10, 31),
      invoice_layout: "standard",
      invoice_date: Date.new(2025, 10, 31)
    )
    invoice.expects(:invoice_supplier_organizations).returns([ join ])

    invoices_attachment.stubs(:purge)
    invoices_attachment.stubs(:attach).returns([ invoice_record ])

    invoice.stubs(:paper).returns(nil)
    Oroshi::Invoice.stubs(:find).returns(invoice)
    Oroshi::Documents::Invoice.stubs(:new).returns(oroshi_invoice)

    Oroshi::InvoiceJob.perform_now(1, @message.id)
  end

  test "resets join by purging invoices and resetting passwords" do
    supplier_org = stub(id: 1, entity_name: "Test Supplier")
    invoices_attachment = stub
    invoice_record = stub(id: 1)
    invoice_record.stubs(:save!).returns(true)
    oroshi_invoice = stub(render: "PDF content")

    join = stub(
      supplier_organization: supplier_org,
      invoices: invoices_attachment
    )
    join.stubs(:transaction).yields
    join.stubs(:update!)
    join.expects(:completed=).with(false)

    invoice = stub(
      id: 1,
      start_date: Date.new(2025, 10, 1),
      end_date: Date.new(2025, 10, 31),
      invoice_layout: "standard",
      invoice_date: Date.new(2025, 10, 31),
      invoice_supplier_organizations: [ join ]
    )

    invoices_attachment.expects(:purge)
    invoices_attachment.stubs(:attach).returns([ invoice_record ])

    invoice.stubs(:paper).returns(nil)
    Oroshi::Invoice.stubs(:find).returns(invoice)
    Oroshi::Documents::Invoice.stubs(:new).returns(oroshi_invoice)

    Oroshi::InvoiceJob.perform_now(1, @message.id)
  end

  test "creates PDFs for both organization and supplier formats" do
    supplier_org = stub(id: 1, entity_name: "Test Supplier")
    invoices_attachment = stub
    invoice_record = stub(id: 1)
    invoice_record.stubs(:save!).returns(true)
    oroshi_invoice = stub(render: "PDF content")

    join = stub(
      supplier_organization: supplier_org,
      invoices: invoices_attachment
    )
    join.stubs(:transaction).yields
    join.stubs(:update!)
    join.stubs(:completed=)

    invoice = stub(
      id: 1,
      start_date: Date.new(2025, 10, 1),
      end_date: Date.new(2025, 10, 31),
      invoice_layout: "standard",
      invoice_date: Date.new(2025, 10, 31),
      invoice_supplier_organizations: [ join ]
    )

    invoices_attachment.stubs(:purge)
    invoices_attachment.stubs(:attach).returns([ invoice_record ])

    invoice.stubs(:paper).returns(nil)
    Oroshi::Invoice.stubs(:find).returns(invoice)
    Oroshi::Documents::Invoice.expects(:new).twice.returns(oroshi_invoice)

    Oroshi::InvoiceJob.perform_now(1, @message.id)
  end

  test "attaches PDFs twice (organization and supplier formats)" do
    supplier_org = stub(id: 1, entity_name: "Test Supplier")
    invoices_attachment = stub
    invoice_record = stub(id: 1)
    invoice_record.stubs(:save!).returns(true)
    oroshi_invoice = stub(render: "PDF content")

    join = stub(
      supplier_organization: supplier_org,
      invoices: invoices_attachment
    )
    join.stubs(:transaction).yields
    join.stubs(:update!)
    join.stubs(:completed=)

    invoice = stub(
      id: 1,
      start_date: Date.new(2025, 10, 1),
      end_date: Date.new(2025, 10, 31),
      invoice_layout: "standard",
      invoice_date: Date.new(2025, 10, 31),
      invoice_supplier_organizations: [ join ]
    )

    invoices_attachment.stubs(:purge)
    invoices_attachment.expects(:attach).twice.returns([ invoice_record ])

    invoice.stubs(:paper).returns(nil)
    Oroshi::Invoice.stubs(:find).returns(invoice)
    Oroshi::Documents::Invoice.stubs(:new).returns(oroshi_invoice)

    Oroshi::InvoiceJob.perform_now(1, @message.id)
  end

  test "updates join with passwords and completion status" do
    supplier_org = stub(id: 1, entity_name: "Test Supplier")
    invoices_attachment = stub
    invoice_record = stub(id: 1)
    invoice_record.stubs(:save!).returns(true)
    oroshi_invoice = stub(render: "PDF content")

    join = stub(
      supplier_organization: supplier_org,
      invoices: invoices_attachment
    )
    join.stubs(:transaction).yields
    join.stubs(:update!)
    join.stubs(:completed=)
    join.expects(:update!).with(has_entries(completed: true))

    invoice = stub(
      id: 1,
      start_date: Date.new(2025, 10, 1),
      end_date: Date.new(2025, 10, 31),
      invoice_layout: "standard",
      invoice_date: Date.new(2025, 10, 31),
      invoice_supplier_organizations: [ join ]
    )

    invoices_attachment.stubs(:purge)
    invoices_attachment.stubs(:attach).returns([ invoice_record ])

    invoice.stubs(:paper).returns(nil)
    Oroshi::Invoice.stubs(:find).returns(invoice)
    Oroshi::Documents::Invoice.stubs(:new).returns(oroshi_invoice)

    Oroshi::InvoiceJob.perform_now(1, @message.id)
  end

  test "completes and broadcasts without a host Message model (engine-only hosts)" do
    Oroshi::JobMessage.stubs(:available?).returns(false)
    supply_date = create(:oroshi_supply_date)
    invoice = create(:oroshi_invoice, supply_dates: [ supply_date ])
    Oroshi::Documents::Invoice.any_instance.stubs(:render).returns("%PDF-1.4 stub")
    Oroshi::Invoice.any_instance.expects(:broadcast_replace).once

    Oroshi::InvoiceJob.perform_now(invoice.id, nil)

    invoice.invoice_supplier_organizations.each do |join|
      assert join.reload.completed?
      assert_equal 2, join.invoices.count
    end
  end

  test "a failed render keeps the old files and passwords and fails the message" do
    invoice = create(:oroshi_invoice, supply_dates: [ create(:oroshi_supply_date) ])
    Oroshi::Documents::Invoice.any_instance.stubs(:render).returns("%PDF-1.4 old")
    Oroshi::InvoiceJob.perform_now(invoice.id, nil)
    join = invoice.invoice_supplier_organizations.first.reload
    old = [ join.invoices.map(&:blob_id).sort, join.passwords ]

    Oroshi::Documents::Invoice.any_instance.stubs(:render).returns("%PDF-1.4 new").then.raises(RuntimeError, "boom")
    assert_raises(RuntimeError) { Oroshi::InvoiceJob.perform_now(invoice.id, @message.id) }

    join.reload
    assert_equal old, [ join.invoices.map(&:blob_id).sort, join.passwords ]
    assert_not join.completed?, "stale files must not be mailed"
    assert_nil @message.reload.state
    assert_equal I18n.t("oroshi.invoices.messages.create_failed"), @message.message
  end
end
