require "open3"

class DocumentVersion < ApplicationRecord
  FORMATS = %w[pdf docx txt md].freeze
  SUPPORTED_CONTENT_TYPES = {
    "application/pdf" => "pdf",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document" => "docx",
    "text/plain" => "txt",
    "text/markdown" => "md"
  }.freeze

  belongs_to :document
  belongs_to :uploaded_by, class_name: "Member"

  has_one_attached :file

  delegate :organization, to: :document
  delegate :organization_id, to: :document

  validates :version_number, :uploaded_at, :file_format, presence: true
  validates :version_number, uniqueness: { scope: :document_id }
  validates :file_format, inclusion: { in: FORMATS }
  validate :file_presence

  scope :reverse_chronological, -> { order(version_number: :desc, created_at: :desc) }

  def self.detect_format(file)
    filename = file.respond_to?(:original_filename) ? file.original_filename.to_s : file.filename.to_s
    content_type = file.respond_to?(:content_type) ? file.content_type.to_s : ""

    SUPPORTED_CONTENT_TYPES[content_type] || filename.split(".").last.to_s.downcase
  end

  def filename
    file.filename.to_s if file.attached?
  end

  def refresh_extracted_text!
    return update!(extracted_text: nil) unless file.attached?

    extracted = file.open do |tempfile|
      case file_format
      when "pdf"
        run_command("/opt/homebrew/bin/pdftotext", tempfile.path, "-")
      when "docx"
        run_command("/usr/bin/textutil", "-convert", "txt", "-stdout", tempfile.path)
      else
        File.read(tempfile.path)
      end
    end

    update!(extracted_text: extracted.to_s.squish)
  rescue StandardError => error
    update_columns(extracted_text: nil, updated_at: Time.current)
    SystemError.capture!(
      error:,
      module_name: "documents.text_extraction",
      severity: "warning",
      organization:,
      source: self,
      context: { document_id: document.id, document_version_id: id, file_format: }
    )
  end

  private
    def file_presence
      errors.add(:file, "must be attached") unless file.attached?
    end

    def run_command(*command)
      output, errors, status = Open3.capture3(*command)
      raise errors.presence || "Command failed" unless status.success?

      output
    end
end
