# frozen_string_literal: true

require "open3"
require "tmpdir"

module Oroshi
  # Password-protects a PDF (AES-256) with the qpdf command line tool.
  #
  # Typst cannot write encrypted PDFs, so invoices that are delivered with a password
  # are encrypted after rendering. qpdf must be installed on the host
  # (Debian/Ubuntu: apt-get install qpdf, macOS: brew install qpdf).
  module PdfEncryptor
    class Unavailable < StandardError; end
    class Error < StandardError; end

    class << self
      # @param pdf [String] PDF bytes
      # @param password [String] user and owner password
      # @return [String] encrypted PDF bytes
      def encrypt(pdf, password)
        return pdf if password.blank?
        raise Unavailable, "qpdf is required to password-protect PDFs but was not found on PATH" unless available?

        Dir.mktmpdir("oroshi-pdf") do |dir|
          input = File.join(dir, "in.pdf")
          output = File.join(dir, "out.pdf")
          File.binwrite(input, pdf)
          _out, err, status = Open3.capture3("qpdf", "--encrypt", password, password, "256", "--",
                                             input, output)
          raise Error, "qpdf failed: #{err}" unless status.success? || status.exitstatus == 3 # 3 = warnings

          File.binread(output)
        end
      end

      def available?
        return @available unless @available.nil?

        @available = system("qpdf", "--version", out: File::NULL, err: File::NULL) ? true : false
      rescue SystemCallError
        @available = false
      end
    end
  end
end
