# frozen_string_literal: true

# Carmen keeps its locale per thread, so setting it once here only covers the boot
# thread: job threads fell back to English ("Hyogo" for 兵庫県 in mails). A locale
# set by the current request still wins.
if defined?(Carmen)
  Carmen.i18n_backend.singleton_class.prepend(
    Module.new do
      def locale
        super || "ja"
      end
    end
  )
  Carmen.i18n_backend.locale = :ja
end
