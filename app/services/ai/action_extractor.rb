module Ai
  class ActionExtractor < BaseAssistant
    def call(meeting:, notes_text:)
      ensure_available!("analysis")

      client.generate_json(
        system_prompt: "You extract practical follow-up actions from meeting notes. Keep each action short, specific, and outcome-focused. Suggest a due-on offset in days if a clear timeframe is implied; otherwise use 7.",
        user_prompt: <<~PROMPT,
          Organisation: #{organization.settings_resolver.organization_display_name}
          Meeting: #{meeting.title} on #{I18n.l(meeting.held_on, format: :long)}

          Notes:
          #{notes_text}
        PROMPT
        schema_name: "action_extraction",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            actions: {
              type: "array",
              items: {
                type: "object",
                additionalProperties: false,
                properties: {
                  title: { type: "string" },
                  details: { type: "string" },
                  due_in_days: { type: "integer" }
                },
                required: %w[title details due_in_days]
              }
            }
          },
          required: [ "actions" ]
        }
      )
    end
  end
end
