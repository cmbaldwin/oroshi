# frozen_string_literal: true

# Optional progress tracking for background jobs.
#
# funabiki-online ships a `Message` model that jobs update with progress and
# generated files. The Oroshi engine does not define it, so every lookup is
# optional: when the host app has no `Message` model (or no id was passed) the
# helpers return nil and callers use safe navigation, letting the job finish.
module Oroshi::JobMessage
  module_function

  def available?
    defined?(::Message) && ::Message.respond_to?(:find_by) && ::Message.table_exists?
  rescue ActiveRecord::ActiveRecordError
    false
  end

  def find(message_id)
    return nil if message_id.blank? || !available?

    ::Message.find_by(id: message_id)
  end

  def create(user_id:, model:, message:, data: {})
    return nil unless available?

    # Host Message schemas differ (funabiki-online has `user`/`model` columns;
    # minimal hosts may not), so only pass attributes the model actually has.
    attrs = { user: user_id, user_id: user_id, model: model, state: false, message: message,
              data: data.merge(expiration: 1.day.from_now) }
    ::Message.create(attrs.select { |key, _| ::Message.attribute_names.include?(key.to_s) })
  end
end
