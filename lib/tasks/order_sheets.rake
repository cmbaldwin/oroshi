# frozen_string_literal: true

# In the engine's own checkout this file is loaded twice (app and engine); a task defined
# twice runs twice, which here would mean two paid calls.
unless Rake::Task.task_defined?("oroshi:order_sheets:check_reading")
  namespace :oroshi do
    namespace :order_sheets do
      desc "Read one sheet with the AI and print the rows; saves nothing. [path] or [path,v2] (default: active layout)"
      task :check_reading, [ :path, :version ] => :environment do |_task, args|
        path = args[:path].to_s
        abort "No such file: #{path}" unless File.file?(path)

        layout = args[:version].present? ? Oroshi::OrderSheetLayout.find_by(version: args[:version]) : Oroshi::OrderSheetLayout.current
        abort "No such layout. Publish one, or pass its version: check_reading[path,v1]" unless layout

        upload = File.open(path, "rb") { |file| Oroshi::OrderSheets::UploadCheck.call(file, filename: path) }
        abort I18n.t("oroshi.order_sheets.errors.#{upload.error}") unless upload.ok?

        begin
          result = Oroshi::OrderSheets::Extract.new.read(upload.data, upload.content_type, layout: layout,
                                                         pinned: args[:version].present?)
        rescue Oroshi::OrderSheets::GeminiClient::Error => error
          abort "#{error.message}: #{I18n.t("oroshi.order_sheets.errors.#{error.code}")}"
        end

        puts "layout=#{result.layout.version} model=#{result.model} elapsed_ms=#{result.elapsed_ms}"
        puts "stamp=#{result.stamp.inspect} date_iso=#{result.json["date_iso"].inspect} usage=#{result.usage.to_json}"
        puts "#{result.rows.size} rows"
        result.rows.each { |row| puts row.compact.to_json }
      end
    end
  end
end
