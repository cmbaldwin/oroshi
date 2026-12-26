# frozen_string_literal: true

require "typst"
require "json"

module Oroshi
  # Compiles the Typst document templates in app/views/oroshi/typst into PDF bytes.
  #
  #   Oroshi::TypstRenderer.render("shipping_chart", data: { ... }, paper: :b4, orientation: :landscape)
  #   # => "%PDF-1.7..."
  #
  # Data is handed to Typst as one JSON string through sys.inputs and decoded in the
  # template with json(bytes(sys.inputs.data)), so user-entered text is never parsed as
  # Typst markup or code.
  module TypstRenderer
    class Error < StandardError; end

    PAPERS = { a4: "a4", b4: "jis-b4", a3: "a3" }.freeze
    ORIENTATIONS = %i[portrait landscape].freeze

    class << self
      # @param template [String, Symbol] template name without extension, e.g. "shipping_chart"
      # @param data [Hash] JSON-serializable document data
      # @param paper [Symbol, String] :a4, :b4 (JIS B4) or :a3
      # @param orientation [Symbol, String] :portrait or :landscape
      # @return [String] PDF bytes (binary)
      def render(template, data:, paper: :a4, orientation: :portrait)
        file = template_path(template)
        document = ::Typst::Base.new(file.to_s, {
                           root: template_dir.to_s,
                           font_paths: [ font_dir.to_s ],
                           ignore_system_fonts: true,
                           sys_inputs: {
                             "data" => JSON.generate(data),
                             "paper" => PAPERS.fetch(normalize_paper(paper)),
                             "orientation" => normalize_orientation(orientation).to_s
                           }
                         }).compile(:pdf)
        log_warnings(template, document.warnings)
        document.document
      rescue ArgumentError => e
        raise Error, "Typst template #{template} failed to compile: #{e.message}"
      ensure
        # Typst caches every compile for the life of the process (about 12 MB per
        # document here) and never evicts on its own. Our data differs each time.
        ::Typst.clear_cache
      end

      # Turns a user-supplied paper value ("a4", "B4", nil) into a PAPERS key.
      def normalize_paper(paper, default: :a4)
        key = paper.to_s.downcase.delete_prefix("jis-").to_sym
        PAPERS.key?(key) ? key : default
      end

      def normalize_orientation(orientation, default: :portrait)
        key = orientation.to_s.downcase.to_sym
        ORIENTATIONS.include?(key) ? key : default
      end

      def template_dir
        Oroshi::Engine.root.join("app/views/oroshi/typst")
      end

      def font_dir
        Oroshi::Engine.root.join("app/assets/fonts")
      end

      private

      def template_path(template)
        name = template.to_s
        raise Error, "Invalid template name: #{name}" unless name.match?(/\A[a-z0-9_]+\z/)

        path = template_dir.join("#{name}.typ")
        raise Error, "Unknown Typst template: #{name}" unless path.exist?

        path
      end

      def log_warnings(template, warnings)
        return if warnings.blank?

        Rails.logger.warn("[Oroshi::TypstRenderer] #{template}: #{warnings.join("\n")}")
      end
    end
  end
end
