module Ai
  class DecisionExtractor < BaseAssistant
    def call(meeting:, notes_text:)
      ensure_available!("summaries")

      client.generate_json(
        system_prompt: "You extract formal governance decisions from meeting notes. Be concise, factual, and tentative where needed. Never invent legal certainty. Return only decisions that are explicit or strongly implied.",
        user_prompt: <<~PROMPT,
          Organisation: #{organization.settings_resolver.organization_display_name}
          Meeting: #{meeting.title} on #{I18n.l(meeting.held_on, format: :long)}

          Notes:
          #{notes_text}
        PROMPT
        schema_name: "decision_extraction",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            decisions: {
              type: "array",
              items: {
                type: "object",
                additionalProperties: false,
                properties: {
                  title: { type: "string" },
                  summary: { type: "string" }
                },
                required: %w[title summary]
              }
            }
          },
          required: [ "decisions" ]
        }
      )
    end
  end
end
