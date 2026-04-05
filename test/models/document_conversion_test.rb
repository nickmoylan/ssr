require "test_helper"

class DocumentConversionTest < ActiveSupport::TestCase
  def with_stubbed_add_version_failure
    original = Document.instance_method(:add_version!)

    Document.define_method(:add_version!) do |*args, **kwargs|
      if title.include?("(DOCX)") || title.include?("(PDF)")
        raise ActiveRecord::RecordInvalid.new(DocumentVersion.new.tap { |version| version.errors.add(:file, "could not be attached") })
      end

      original.bind_call(self, *args, **kwargs)
    end

    yield
  ensure
    Document.define_method(:add_version!, original)
  end

  def with_stubbed_environment_support(ready:, reason:)
    DocumentConversion.singleton_class.alias_method :__codex_original_environment_support_for, :environment_support_for
    DocumentConversion.singleton_class.define_method(:environment_support_for) { |**| [ ready, reason ] }
    yield
  ensure
    DocumentConversion.singleton_class.alias_method :environment_support_for, :__codex_original_environment_support_for
    DocumentConversion.singleton_class.remove_method :__codex_original_environment_support_for
  end

  test "pdf to docx conversion creates a new document without overwriting the source" do
    document = organizations(:harbour).documents.create!(
      title: "Constitution reference",
      description: "PDF source document.",
      document_type: document_types(:constitution),
      document_category: document_categories(:compliance),
      visibility: "committee_only",
      uploaded_by: members(:chair)
    )

    document.add_version!(
      file: Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/sample.pdf"), "application/pdf"),
      uploaded_by: members(:chair),
      notes: "PDF source"
    )

    conversion = document.request_conversion!(target_format: "docx", requested_by: members(:chair))

    assert_difference -> { Document.count } do
      conversion.perform!
    end

    assert_equal "completed", conversion.reload.status
    assert_equal "docx", conversion.output_document.current_version.file_format
    assert_equal document.id, conversion.source_document_id
    assert_equal "pdf", document.reload.current_version.file_format
  end

  test "conversion is rejected before queueing when the environment cannot support it" do
    document = organizations(:harbour).documents.create!(
      title: "Policy source",
      description: "DOCX source document.",
      document_type: document_types(:policy),
      document_category: document_categories(:general),
      visibility: "committee_only",
      uploaded_by: members(:chair)
    )

    document.add_version!(
      file: Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/sample.docx"), "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
      uploaded_by: members(:chair),
      notes: "DOCX source"
    )

    with_stubbed_environment_support(ready: false, reason: "DOCX to PDF conversion needs textutil and cupsfilter on the server.") do
      error = assert_raises(ActiveRecord::RecordInvalid) do
        document.request_conversion!(target_format: "pdf", requested_by: members(:chair))
      end

      assert_equal "DOCX to PDF conversion needs textutil and cupsfilter on the server.", error.record.errors.full_messages.to_sentence
      assert_equal 0, document.source_conversions.count
    end
  end

  test "failed converted output does not leave an orphan document behind" do
    document = organizations(:harbour).documents.create!(
      title: "Constitution reference",
      description: "PDF source document.",
      document_type: document_types(:constitution),
      document_category: document_categories(:compliance),
      visibility: "committee_only",
      uploaded_by: members(:chair)
    )

    document.add_version!(
      file: Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/sample.pdf"), "application/pdf"),
      uploaded_by: members(:chair),
      notes: "PDF source"
    )

    conversion = document.request_conversion!(target_format: "docx", requested_by: members(:chair))

    with_stubbed_add_version_failure do
      assert_no_difference -> { Document.count } do
        assert_raises(ActiveRecord::RecordInvalid) { conversion.perform! }
      end
    end

    assert_equal "failed", conversion.reload.status
    assert_nil conversion.output_document
    refute Document.exists?(title: "Constitution reference (DOCX)")
  end
end
