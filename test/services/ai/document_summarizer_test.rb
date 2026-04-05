require "test_helper"

module Ai
  class DocumentSummarizerTest < ActiveSupport::TestCase
    def with_stubbed_constructor(klass, replacement)
      singleton = class << klass; self; end
      singleton.alias_method :__codex_original_new, :new
      singleton.define_method(:new) { |*| replacement }
      yield
    ensure
      singleton.alias_method :new, :__codex_original_new
      singleton.remove_method :__codex_original_new
    end

    test "raises a visible error when the document has no extracted text yet" do
      document = organizations(:harbour).documents.create!(
        title: "Unreadable document",
        description: "No extracted text yet.",
        document_type: document_types(:general),
        document_category: document_categories(:general),
        visibility: "committee_only",
        uploaded_by: members(:chair)
      )

      document.document_versions.create!(
        uploaded_by: members(:chair),
        uploaded_at: Time.current,
        version_number: 1,
        notes: "Binary file",
        file_format: "pdf",
        extracted_text: "",
        file: Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/sample.pdf"), "application/pdf")
      )
      document.update!(current_version: document.document_versions.last)

      assistant = Ai::DocumentSummarizer.new(organization: organizations(:harbour), member: members(:chair))
      organizations(:harbour).ai_setting.update!(
        provider_name: "openai",
        provider_model: "gpt-4o-mini",
        provider_api_key: "sk-test-123",
        enabled: true,
        summaries_enabled: true
      )

      error = assert_raises(Ai::UnavailableError) do
        assistant.call(document:)
      end

      assert_equal "This document does not have readable text yet. Upload a supported file before running AI assist.", error.message
    end

    test "returns review ready summary payload from the ai client" do
      document = organizations(:harbour).documents.create!(
        title: "Roster notes",
        description: "Working note set.",
        document_type: document_types(:general),
        document_category: document_categories(:operations),
        visibility: "members",
        uploaded_by: members(:chair)
      )

      document.add_version!(
        file: Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/constitution.txt"), "text/plain"),
        uploaded_by: members(:chair),
        notes: "Plain-text source"
      )
      document.reload
      document.current_version.update!(extracted_text: "Roster notes for the next running day.")

      organizations(:harbour).ai_setting.update!(
        provider_name: "openai",
        provider_model: "gpt-4o-mini",
        provider_api_key: "sk-test-123",
        enabled: true,
        summaries_enabled: true
      )

      fake_client = Object.new
      fake_client.define_singleton_method(:generate_json) do |**payload|
        raise "missing prompt" unless payload[:user_prompt].include?("Roster notes")
        raise "missing types" unless payload[:user_prompt].include?("General")

        {
          "summary" => "Practical roster summary.",
          "key_points" => [ "Point one", "Point two" ],
          "document_type_id" => DocumentType.find_by!(code: "policy").id.to_s
        }
      end

      result = nil

      with_stubbed_constructor(Ai::Client, fake_client) do
        result = Ai::DocumentSummarizer.new(organization: organizations(:harbour), member: members(:chair)).call(document:)
      end

      assert_equal "Practical roster summary.", result.fetch("summary")
      assert_equal 2, result.fetch("key_points").size
    end
  end
end
