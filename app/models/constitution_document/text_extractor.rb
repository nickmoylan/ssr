require "cgi"
require "open3"
require "tempfile"

class ConstitutionDocument < ApplicationRecord
  class TextExtractor
    def initialize(constitution_document)
      @constitution_document = constitution_document
    end

    def extract_pages
      raise ArgumentError, "A document must be attached before extraction." unless constitution_document.document.attached?

      with_downloaded_file do |file|
        case content_type
        when "application/pdf"
          extract_pdf_pages(file.path)
        when "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
          [ { page_number: 1, text: extract_docx_text(file.path) } ]
        else
          [ { page_number: 1, text: constitution_document.document.download.force_encoding("UTF-8").scrub } ]
        end
      end
    end

    private
      attr_reader :constitution_document

      def content_type
        constitution_document.document.blob.content_type.presence || Marcel::MimeType.for(constitution_document.filename)
      end

      def with_downloaded_file
        extension = File.extname(constitution_document.filename.to_s)
        Tempfile.create([ "constitution", extension ]) do |file|
          file.binmode
          file.write(constitution_document.document.download)
          file.flush
          yield file
        end
      end

      def extract_pdf_pages(path)
        text, status = Open3.capture2("pdftotext", path, "-")
        raise "PDF text extraction failed." unless status.success?

        text.split("\f").each_with_index.map do |page_text, index|
          { page_number: index + 1, text: page_text.to_s.force_encoding("UTF-8").scrub }
        end
      end

      def extract_docx_text(path)
        xml, status = Open3.capture2("unzip", "-p", path, "word/document.xml")
        raise "DOCX text extraction failed." unless status.success?

        CGI.unescapeHTML(
          xml
            .gsub(/<\/w:p>/, "\n\n")
            .gsub(/<w:tab\/>/, "\t")
            .gsub(/<w:br\/>/, "\n")
            .gsub(/<[^>]+>/, "")
        ).squish.gsub(/(?<=\.)\s+/, " ")
      end
  end
end
