# frozen_string_literal: true

require "test_helper"

class Oroshi::MailDeliveryGuardJobTest < ActiveJob::TestCase
  setup do
    Oroshi.configuration.mail_alert_to = "alerts@example.com"
    Rails.stubs(:cache).returns(ActiveSupport::Cache::MemoryStore.new)
    Oroshi::MailDeliveryGuardJob.any_instance.stubs(:last_mail_run_at).returns(Time.current)
    ActionMailer::Base.deliveries.clear
    @invoice = create(:oroshi_invoice, send_email: true, sent_at: nil, send_at: 2.hours.ago)
  end

  teardown { Oroshi.configuration.mail_alert_to = nil }

  test "alerts once an hour about an overdue invoice without changing it" do
    before = @invoice.reload.attributes

    assert_raises(Oroshi::MailDeliveryGuardJob::Alert) { Oroshi::MailDeliveryGuardJob.perform_now }
    Oroshi::MailDeliveryGuardJob.perform_now

    assert_equal [ [ "alerts@example.com" ] ], ActionMailer::Base.deliveries.map(&:to)
    assert_includes ActionMailer::Base.deliveries.first.body.to_s, @invoice.id.to_s
    assert_equal before, @invoice.reload.attributes
  end

  test "does nothing while no alert address is configured" do
    Oroshi.configuration.mail_alert_to = nil
    Oroshi::MailDeliveryGuardJob.perform_now
    assert_empty ActionMailer::Base.deliveries
  end

  test "canary mail carries an attachment" do
    mail = Oroshi::CanaryMailer.canary("ops@example.com").deliver_now
    assert_equal [ "ops@example.com" ], mail.to
    assert_equal [ "canary.txt" ], mail.attachments.map(&:filename)
    assert_includes mail.text_part.body.decoded, mail.subject.split.last
  end
end
