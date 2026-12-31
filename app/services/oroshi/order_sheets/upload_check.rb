# frozen_string_literal: true

require "combine_pdf"

# Checks one uploaded sheet by its content; the name and the sent content type are not trusted.
#
#   result = Oroshi::OrderSheets::UploadCheck.call(params[:file])
#   result.ok? ? scan.file.attach(result.attachment) : t("oroshi.order_sheets.errors.#{result.error}")
module Oroshi::OrderSheets::UploadCheck
  MAX_BYTES = 14.megabytes # base64 adds a third and a request must stay under 20 MB
  MAX_FILES = 10           # per upload request; enforced by the caller
  MAX_SIDE = 12_000
  TYPES = %w[application/pdf image/jpeg image/png image/webp].freeze
  HEIC_TYPES = %w[image/heic image/heif image/heic-sequence image/heif-sequence].freeze

  # A few KB of PDF can hold gigabytes. CombinePDF unpacks object streams only, all through
  # this one method, so the limit sits here; it applies only inside UploadCheck.
  module InflateBudget
    MAX_BYTES = 10.megabytes

    def self.limit
      Thread.current[:oroshi_inflate_budget] = MAX_BYTES
      yield
    ensure
      Thread.current[:oroshi_inflate_budget] = nil
    end

    def inflate_object(object = nil)
      if Thread.current[:oroshi_inflate_budget] && object.is_a?(Hash)
        filters = Array.wrap(object[:Filter])
        raise ArgumentError, "unexpected filter" unless filters.all?(Symbol)

        filters.take_while { |f| f == :FlateDecode }.inject(object[:raw_stream_content].to_s) { |data, _| spend(data) }
      end
      super
    end

    private

    # Unpacks one layer in small pieces and stops once the budget is used up.
    def spend(data)
      out = +"".b
      Zlib::Inflate.new.inflate(data) do |piece|
        raise ArgumentError, "PDF unpacks to too much data" if (Thread.current[:oroshi_inflate_budget] -= piece.bytesize).negative?

        out << piece
      end
      out
    end
  end
  CombinePDF::PDFFilter.singleton_class.prepend(InflateBudget)

  Result = Struct.new(:data, :content_type, :filename, :error) do
    def ok? = error.nil?
    def attachment = { io: StringIO.new(data), filename: filename, content_type: content_type, identify: false }
  end

  class << self
    def call(upload, filename: upload.try(:original_filename))
      data = upload.read(MAX_BYTES + 1).to_s.b
      type = Marcel::MimeType.for(StringIO.new(data))
      Result.new(data, type, clean_name(filename), error_for(data, type))
    end

    private

    def clean_name(name)
      name = name.to_s.dup.force_encoding(Encoding::UTF_8).scrub.tr("\\", "/").delete("\u0000")
      name = File.basename(name)
      return "sheet" if name.in?([ "", ".", "/", ".." ])
      return name if name.length <= 120

      ext = File.extname(name).first(10)
      name.first(120 - ext.length) + ext
    end

    def error_for(data, type)
      return :empty if data.empty?
      return :too_large if data.bytesize > MAX_BYTES
      return :heic if type.in?(HEIC_TYPES)
      return :unsupported_type unless type.in?(TYPES)

      type == "application/pdf" ? pdf_error(data) : image_error(data, type)
    end

    def pdf_error(data)
      pages = InflateBudget.limit { CombinePDF.parse(data, raise_on_encrypted: true).pages.size }
      :multi_page unless pages == 1
    rescue CombinePDF::EncryptionError
      :encrypted_pdf
    rescue StandardError, SystemStackError # the parser raises many kinds on odd files, and recurses into nested ones
      :unreadable_pdf
    end

    def image_error(data, type)
      width, height = dimensions(data, type)
      return :unreadable_image unless width.to_i.positive? && height.to_i.positive?

      :image_too_large if [ width, height ].max > MAX_SIDE
    end

    # [width, height] from the file header; nil when it cannot be found.
    def dimensions(data, type)
      case type
      when "image/png" then data.byteslice(16, 8)&.unpack("NN")
      when "image/jpeg" then jpeg_dimensions(data)
      when "image/webp" then webp_dimensions(data)
      end
    end

    # Walks the segments to the first start-of-frame marker.
    def jpeg_dimensions(data)
      at = 2
      while at + 9 <= data.bytesize && data.getbyte(at) == 0xFF
        marker = data.getbyte(at + 1)
        next at += 1 if marker == 0xFF # fill byte

        return data.byteslice(at + 5, 4).unpack("nn").reverse if (0xC0..0xCF).cover?(marker) && ![ 0xC4, 0xC8, 0xCC ].include?(marker)

        at += 2 + data.byteslice(at + 2, 2).unpack1("n")
      end
      nil
    end

    def webp_dimensions(data)
      return if data.bytesize < 30

      case data.byteslice(12, 4)
      when "VP8X" then [ 24, 27 ].map { |i| (data.byteslice(i, 3) + "\0".b).unpack1("V") + 1 }
      when "VP8 " then data.byteslice(26, 4).unpack("vv").map { |v| v & 0x3FFF }
      when "VP8L"
        bits = data.byteslice(21, 4).unpack1("V")
        [ (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1 ]
      end
    end
  end
end
