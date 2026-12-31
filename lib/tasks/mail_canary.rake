# frozen_string_literal: true

namespace :oroshi do
  desc 'Send a test mail through the configured delivery method: rails "oroshi:mail_canary[you@example.com]"'
  task :mail_canary, [ :address ] => :environment do |_task, args|
    address = args[:address].to_s.strip
    abort('usage: rails "oroshi:mail_canary[you@example.com]"') unless address.include?("@")

    mail = Oroshi::CanaryMailer.canary(address).deliver_now
    puts "delivered via #{ActionMailer::Base.delivery_method} id=#{mail.message_id}"
  end
end
