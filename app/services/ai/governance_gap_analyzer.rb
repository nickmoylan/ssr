module Ai
  class GovernanceGapAnalyzer < BaseAssistant
    def call(organization:)
      ensure_available!("analysis")

      client.generate_json(
        system_prompt: "You review governance execution gaps for a volunteer organisation. Suggest practical next steps without claiming legal certainty. Use only these suggestion kinds: create_meeting, create_action, attach_document. Keep titles concise and details practical.",
        user_prompt: <<~PROMPT,
          Organisation: #{organization.settings_resolver.organization_display_name}

          Current governance gaps:
          #{JSON.pretty_generate(organization.settings_resolver.governance_execution_gaps)}
        PROMPT
        schema_name: "governance_gap_analyzer",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            suggestions: {
              type: "array",
              items: {
                type: "object",
                additionalProperties: false,
                properties: {
                  kind: { type: "string", enum: %w[create_meeting create_action attach_document] },
                  title: { type: "string" },
                  details: { type: "string" },
                  due_in_days: { type: "integer" },
                  meeting_kind: { type: "string", enum: Meeting::KINDS }
                },
                required: %w[kind title details due_in_days meeting_kind]
              }
            }
          },
          required: [ "suggestions" ]
        }
      )
    end
  end
end
