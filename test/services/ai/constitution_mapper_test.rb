require "test_helper"

module Ai
  class ConstitutionMapperTest < ActiveSupport::TestCase
    def with_stubbed_constructor(klass, replacement)
      singleton = class << klass; self; end
      singleton.alias_method :__codex_original_new, :new
      singleton.define_method(:new) { |*| replacement }
      yield
    ensure
      singleton.alias_method :new, :__codex_original_new
      singleton.remove_method :__codex_original_new
    end

    test "returns review ready constitution mappings from the ai client" do
      organizations(:harbour).ai_setting.update!(
        provider_name: "openai",
        provider_model: "gpt-4o-mini",
        provider_api_key: "sk-test-123",
        enabled: true,
        analysis_enabled: true
      )

      constitution_document = organizations(:harbour).constitution_documents.create!(
        version_label: "Working Constitution",
        effective_on: Date.new(2026, 1, 1),
        document: Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/constitution.txt"), "text/plain")
      )
      constitution_document.extract_clauses!

      fake_client = Object.new
      fake_client.define_singleton_method(:generate_json) do |**payload|
        raise "missing requirement data" unless payload[:user_prompt].include?("constitution_purpose_clause")
        raise "missing clause data" unless payload[:user_prompt].include?("\"clause_number\": \"1\"")

        {
          "mappings" => [
            {
              "requirement_id" => ComplianceRequirement.find_by!(code: "constitution_purpose_clause").id,
              "clause_number" => "1",
              "status" => "aligned",
              "rationale" => "Clause 1 states the organisation's purpose."
            }
          ]
        }
      end

      result = nil

      with_stubbed_constructor(Ai::Client, fake_client) do
        result = Ai::ConstitutionMapper.new(organization: organizations(:harbour), member: members(:chair)).call(constitution_document:)
      end

      assert_equal 1, result.fetch("mappings").size
      assert_equal "aligned", result.fetch("mappings").first.fetch("status")
    end
  end
end
