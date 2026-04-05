require "fileutils"
require "open3"
require "tempfile"

class DocumentConversion < ApplicationRecord
  STATUSES = %w[pending processing completed failed].freeze
  FORMATS = %w[pdf docx].freeze
  COMMAND_PATHS = {
    pdftotext: "/opt/homebrew/bin/pdftotext",
    textutil: "/usr/bin/textutil",
    cupsfilter: "/usr/sbin/cupsfilter"
  }.freeze

  belongs_to :organization
  belongs_to :source_document, class_name: "Document"
  belongs_to :source_version, class_name: "DocumentVersion"
  belongs_to :output_document, class_name: "Document", optional: true
  belongs_to :requested_by, class_name: "Member"

  validates :source_format, :target_format, :status, presence: true
  validates :source_format, :target_format, inclusion: { in: FORMATS }
  validates :status, inclusion: { in: STATUSES }
  validate :same_organization
  validate :supported_direction

  scope :latest, -> { order(created_at: :desc) }

  def self.environment_ready_for?(source_format:, target_format:)
    environment_support_for(source_format:, target_format:).first
  end

  def self.environment_reason_for(source_format:, target_format:)
    environment_support_for(source_format:, target_format:).last
  end

  def processing?
    status == "processing"
  end

  def completed?
    status == "completed"
  end

  def failed?
    status == "failed"
  end

  def perform!
    update!(status: "processing", started_at: Time.current, error_message: nil)

    source_version.file.open do |tempfile|
      output_path = converted_file_from(tempfile.path)
      created_document = persist_output_document!(output_path)
      update!(status: "completed", completed_at: Time.current, output_document: created_document)
    end
  rescue StandardError => error
    update!(status: "failed", completed_at: Time.current, error_message: error.message.to_s.truncate(500))
    SystemError.capture!(
      error:,
      module_name: "documents.conversion",
      severity: "error",
      organization:,
      source: self,
      context: { source_document_id: source_document_id, source_version_id: source_version_id, target_format: }
    )
    raise
  end

  private
    def self.environment_support_for(source_format:, target_format:)
      case [ source_format.to_s, target_format.to_s ]
      when [ "pdf", "docx" ]
        return [ false, "PDF to DOCX conversion needs pdftotext and textutil on the server." ] unless command_available?(:pdftotext) && command_available?(:textutil)
      when [ "docx", "pdf" ]
        return [ false, "DOCX to PDF conversion needs textutil and cupsfilter on the server." ] unless command_available?(:textutil) && command_available?(:cupsfilter)
      else
        return [ false, "That conversion is not supported." ]
      end

      [ true, nil ]
    end

    def self.command_available?(command_name)
      File.executable?(COMMAND_PATHS.fetch(command_name))
    end

    def converted_file_from(source_path)
      Dir.mktmpdir("document-conversion") do |dir|
        output_path = File.join(dir, "#{File.basename(source_path, ".*")}.#{target_format}")

        case [ source_format, target_format ]
        when [ "pdf", "docx" ]
          extract_pdf_to_docx(source_path, output_path, dir)
        when [ "docx", "pdf" ]
          extract_docx_to_pdf(source_path, output_path, dir)
        else
          raise "Conversion from #{source_format} to #{target_format} is not supported."
        end

        persisted_path = File.join(Dir.tmpdir, "document-conversion-#{id}-#{SecureRandom.hex(6)}.#{target_format}")
        FileUtils.cp(output_path, persisted_path)
        persisted_path
      end
    end

    def extract_pdf_to_docx(source_path, output_path, dir)
      intermediate_text = File.join(dir, "converted.txt")
      run_command("/opt/homebrew/bin/pdftotext", source_path, intermediate_text)
      run_command("/usr/bin/textutil", "-convert", "docx", intermediate_text, "-output", output_path)
    end

    def extract_docx_to_pdf(source_path, output_path, dir)
      intermediate_text = File.join(dir, "converted.txt")
      run_command("/usr/bin/textutil", "-convert", "txt", source_path, "-output", intermediate_text)

      File.open(output_path, "wb") do |file|
        stdout, stderr, status = Open3.capture3("/usr/sbin/cupsfilter", "-m", "application/pdf", intermediate_text)
        raise stderr.presence || "PDF conversion failed" unless status.success?

        file.write(stdout)
      end
    end

    def persist_output_document!(output_path)
      Document.transaction do
        new_document = organization.documents.create!(
          title: "#{source_document.title} (#{target_format.upcase})",
          description: conversion_description,
          document_type: source_document.document_type,
          document_category: source_document.document_category,
          visibility: source_document.visibility,
          uploaded_by: requested_by,
          summary: source_document.summary,
          key_points_json: source_document.key_points_json
        )

        tempfile = Tempfile.new([ "converted-document", ".#{target_format}" ])
        begin
          tempfile.binmode
          IO.copy_stream(output_path, tempfile)
          tempfile.rewind

          new_document.add_version!(
            file: ActionDispatch::Http::UploadedFile.new(
              tempfile: tempfile,
              filename: File.basename(output_path),
              type: mime_type_for(target_format)
            ),
            uploaded_by: requested_by,
            notes: conversion_notes
          )
        ensure
          tempfile.close
        end

        new_document
      end
    ensure
      FileUtils.rm_f(output_path) if output_path.present?
    end

    def conversion_description
      [
        source_document.description.presence,
        "Converted from #{source_format.upcase} on #{I18n.l(Time.current.to_date, format: :long)}."
      ].compact.join("\n\n")
    end

    def conversion_notes
      return "Converted from the current PDF version. Formatting may require cleanup." if target_format == "docx"

      "Converted from the current DOCX version."
    end

    def mime_type_for(format)
      case format
      when "pdf"
        "application/pdf"
      when "docx"
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
      end
    end

    def run_command(*command)
      _output, errors, status = Open3.capture3(*command)
      raise errors.presence || "Command failed" unless status.success?
    end

    def supported_direction
      return if source_format.blank? || target_format.blank?
      return if [ [ "pdf", "docx" ], [ "docx", "pdf" ] ].include?([ source_format, target_format ])

      errors.add(:target_format, "must be a real PDF or DOCX conversion target")
    end

    def same_organization
      errors.add(:source_document, I18n.t("errors.messages.same_organisation")) if source_document && source_document.organization_id != organization_id
      errors.add(:source_version, I18n.t("errors.messages.same_organisation")) if source_version && source_version.organization_id != organization_id
      errors.add(:requested_by, I18n.t("errors.messages.same_organisation")) if requested_by && requested_by.organization_id != organization_id
    end
end
