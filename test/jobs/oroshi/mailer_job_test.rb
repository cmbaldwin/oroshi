# frozen_string_literal: true

require "test_helper"

class Oroshi::MailerJobTest < ActiveJob::TestCase
  setup do
    @message = create(:message)
  end

  # Test perform with invoice_id and message_id
  test "finds invoice and message when both IDs provided" do
    invoice = stub(
      id: 1,
      sent_at: nil,
      invoice_supplier_organizations: [],
      errors: stub(full_messages: [])
    )
    invoice.stubs(:sent_at=)
    invoice.stubs(:save).returns(true)

    Oroshi::Invoice.expects(:find).with(1).returns(invoice)
    Oroshi::JobMessage.expects(:find).with(@message.id).returns(@message)

    Oroshi::MailerJob.perform_now(1, @message.id)
  end

  test "sends notifications and marks invoice as sent on success" do
    supplier_org = stub(id: 1, entity_name: "Supplier 1", email: "supplier@example.com")
    join = stub(
      id: 1,
      completed: true,
      sent_at: nil,
      supplier_organization: supplier_org,
      errors: stub(full_messages: [])
    )
    join.stubs(:sent_at=)
    join.stubs(:completed=)
    join.stubs(:save).returns(true)

    invoice = stub(
      id: 1,
      sent_at: nil,
      invoice_supplier_organizations: [ join ],
      errors: stub(full_messages: [])
    )
    invoice.stubs(:sent_at=)
    invoice.stubs(:save).returns(true)

    mailer_double = stub(deliver_now: true)

    Oroshi::Invoice.stubs(:find).returns(invoice)
    Message.stubs(:find).returns(@message)
    Oroshi::InvoiceMailer.stubs(:invoice_notification).returns(mailer_double)

    Oroshi::MailerJob.perform_now(1, @message.id)

    @message.reload
    assert_equal true, @message.state
    assert_equal "メールを送信しました。", @message.message
  end

  test "updates message with failure status when supplier org is incomplete" do
    supplier_org = stub(id: 1, entity_name: "Supplier 1", email: "supplier@example.com")
    join = stub(
      id: 1,
      completed: false,  # Incomplete!
      sent_at: nil,
      supplier_organization: supplier_org,
      errors: stub(full_messages: [])
    )

    invoice = stub(
      id: 1,
      sent_at: nil,
      invoice_supplier_organizations: [ join ],
      errors: stub(full_messages: [])
    )
    invoice.stubs(:sent_at=)
    invoice.stubs(:save).returns(true)

    Oroshi::Invoice.stubs(:find).returns(invoice)
    Message.stubs(:find).returns(@message)
    Rails.logger.stubs(:error)

    Oroshi::MailerJob.perform_now(1, @message.id)

    @message.reload
    assert_equal false, @message.state
    assert_equal "メールの送信に失敗しました。", @message.message
  end

  test "succeeds even when supplier has no email (sends to company email)" do
    supplier_org = stub(id: 1, entity_name: "相生", email: "")
    join = stub(
      id: 1,
      completed: true,
      sent_at: nil,
      supplier_organization: supplier_org,
      errors: stub(full_messages: [])
    )
    join.stubs(:sent_at=)
    join.stubs(:completed=)
    join.stubs(:save).returns(true)

    invoice = stub(
      id: 1,
      sent_at: nil,
      invoice_supplier_organizations: [ join ],
      errors: stub(full_messages: [])
    )
    invoice.stubs(:sent_at=)
    invoice.stubs(:save).returns(true)

    mailer_double = stub(deliver_now: true)

    Oroshi::Invoice.stubs(:find).returns(invoice)
    Message.stubs(:find).returns(@message)
    Oroshi::InvoiceMailer.stubs(:invoice_notification).returns(mailer_double)
    # Stub logger to allow info logging (job logs when supplier has no email)
    Rails.logger.stubs(:info)

    Oroshi::MailerJob.perform_now(1, @message.id)

    @message.reload
    assert_equal true, @message.state
    assert_equal "メールを送信しました。", @message.message
  end

  # Test perform with no arguments (send all unsent)
  test "finds all unsent invoices when no arguments provided" do
    Oroshi::Invoice.expects(:unsent).returns([])

    Oroshi::MailerJob.perform_now
  end

  test "processes each unsent invoice" do
    supplier_org = stub(id: 1, entity_name: "Supplier 1", email: "supplier@example.com")
    join1 = stub(
      id: 1,
      completed: true,
      sent_at: nil,
      supplier_organization: supplier_org,
      errors: stub(full_messages: [])
    )
    join1.stubs(:sent_at=)
    join1.stubs(:completed=)
    join1.stubs(:save).returns(true)

    join2 = stub(
      id: 2,
      completed: true,
      sent_at: nil,
      supplier_organization: supplier_org,
      errors: stub(full_messages: [])
    )
    join2.stubs(:sent_at=)
    join2.stubs(:completed=)
    join2.stubs(:save).returns(true)

    invoice1 = stub(
      id: 1,
      sent_at: nil,
      invoice_supplier_organizations: [ join1 ],
      errors: stub(full_messages: [])
    )
    invoice1.stubs(:sent_at=)
    invoice1.stubs(:save).returns(true)

    invoice2 = stub(
      id: 2,
      sent_at: nil,
      invoice_supplier_organizations: [ join2 ],
      errors: stub(full_messages: [])
    )
    invoice2.stubs(:sent_at=)
    invoice2.stubs(:save).returns(true)

    mailer_double = stub(deliver_now: true)

    Oroshi::Invoice.stubs(:unsent).returns([ invoice1, invoice2 ])
    Oroshi::InvoiceMailer.stubs(:invoice_notification).returns(mailer_double)

    # Should call save on both invoices
    invoice1.expects(:save).at_least_once
    invoice2.expects(:save).at_least_once

    Oroshi::MailerJob.perform_now
  end

  test "calls send_all_unsent when arguments are nil" do
    Oroshi::Invoice.expects(:unsent).returns([])

    Oroshi::MailerJob.perform_now(nil, nil)
  end

  test "retrying after a partial failure does not mail the sent organization again" do
    supplier_organizations = create_list(:oroshi_supplier_organization, 2)
    invoice = create(:oroshi_invoice, send_email: true, sent_at: nil, send_at: 1.minute.ago, supplier_organizations: supplier_organizations)
    first, second = invoice.invoice_supplier_organizations.order(:id).to_a
    [ first, second ].each { |join| join.update!(completed: true) }
    mail = stub(deliver_now: true)

    Oroshi::InvoiceMailer.expects(:invoice_notification).with(first.id).once.returns(mail)
    Oroshi::InvoiceMailer.expects(:invoice_notification).with(second.id).twice
                         .raises(RuntimeError, "smtp down").then.returns(mail)

    Oroshi::MailerJob.perform_now(invoice.id, @message.id)
    assert_nil invoice.reload.sent_at
    assert_equal false, @message.reload.state

    Oroshi::MailerJob.perform_now
    assert invoice.reload.sent_at
  end

  test "a regenerated invoice is mailed once, also to organizations that got the old one" do
    Oroshi::Documents::Invoice.any_instance.stubs(:render).returns("%PDF-1.4 stub")
    invoice = create(:oroshi_invoice, send_email: true, sent_at: nil, send_at: 1.minute.ago,
                                      supply_dates: [ create(:oroshi_supply_date) ],
                                      supplier_organizations: create_list(:oroshi_supplier_organization, 2))
    Oroshi::InvoiceJob.perform_now(invoice.id, nil)
    first, second = invoice.invoice_supplier_organizations.order(:id).to_a
    mail = stub(deliver_now: true)
    Oroshi::InvoiceMailer.expects(:invoice_notification).with(first.id).twice.returns(mail)
    Oroshi::InvoiceMailer.expects(:invoice_notification).with(second.id).twice
                         .raises(RuntimeError, "smtp down").then.returns(mail)
    Oroshi::MailerJob.perform_now(invoice.id, nil)

    # Edit saved, regeneration still queued: nothing may go out.
    invoice.invoice_supplier_organizations.update_all(completed: false)
    Oroshi::MailerJob.perform_now
    assert_nil invoice.reload.sent_at

    Oroshi::InvoiceJob.perform_now(invoice.id, nil)
    Oroshi::MailerJob.perform_now
    Oroshi::MailerJob.perform_now
    assert invoice.reload.sent_at
  end

  test "invoice and mail jobs share one concurrency key" do
    assert_equal Oroshi::MailerJob.new.concurrency_key, Oroshi::InvoiceJob.new(1, 1).concurrency_key
  end
end
