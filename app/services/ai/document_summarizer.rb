module Ai
  class DocumentSummarizer < BaseAssistant
    def call(document:)
      ensure_available!("summaries")

      extracted_text = document.current_version&.extracted_text.to_s
      raise Ai::UnavailableError, "This document does not have readable text yet. Upload a supported file before running AI assist." if extracted_text.blank?

      client.generate_json(
        system_prompt: "You prepare review-ready document summaries for volunteer organisations. Be clear, careful, and practical. Do not invent facts. If the type is unclear, choose the closest matching configured type.",
        user_prompt: <<~PROMPT,
          Organisation: #{organization.settings_resolver.organization_display_name}
          Document title: #{document.title}
          Current type: #{document.document_type.name}
          Available document types:
          #{available_type_reference}

          Document text:
          #{extracted_text.truncate(12_000)}
        PROMPT
        schema_name: "document_summarizer",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            summary: { type: "string" },
            key_points: {
              type: "array",
              items: { type: "string" },
              minItems: 2,
              maxItems: 6
            },
            document_type_id: {
              type: "string",
              enum: organization.settings_resolver.available_document_types.pluck(:id).map(&:to_s)
            }
          },
          required: %w[summary key_points document_type_id]
        }
      )
    end

    private
      def available_type_reference
        organization.settings_resolver.available_document_types.map do |document_type|
          "- #{document_type.id}: #{document_type.name} (#{document_type.description.presence || document_type.code})"
        end.join("\n")
      end
  end
end
