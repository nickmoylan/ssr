module Ai
  class MeetingReconstructor < BaseAssistant
    def call(capture_session:)
      ensure_available!("analysis")

      client.generate_json(
        system_prompt: "You reconstruct volunteer governance records from meeting notes and transcripts. Output concise, practical summaries. Do not claim certainty. Use ISO dates for held_on and due_on when you can infer them, otherwise leave them blank.",
        user_prompt: <<~PROMPT,
          Organisation: #{organization.settings_resolver.organization_display_name}
          Existing meeting title: #{capture_session.meeting&.title}
          Capture started at: #{capture_session.started_at}

          Raw capture text:
          #{capture_session.combined_capture_text}
        PROMPT
        schema_name: "meeting_reconstructor",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            meeting: {
              type: "object",
              additionalProperties: false,
              properties: {
                title: { type: "string" },
                held_on: { type: "string" },
                location: { type: "string" },
                meeting_kind: { type: "string", enum: Meeting::KINDS }
              },
              required: %w[title held_on location meeting_kind]
            },
            minutes: {
              type: "object",
              additionalProperties: false,
              properties: {
                title: { type: "string" },
                summary: { type: "string" },
                discussion_text: { type: "string" },
                decisions_text: { type: "string" },
                actions_text: { type: "string" }
              },
              required: %w[title summary discussion_text decisions_text actions_text]
            },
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
            },
            actions: {
              type: "array",
              items: {
                type: "object",
                additionalProperties: false,
                properties: {
                  title: { type: "string" },
                  details: { type: "string" },
                  owner_id: { type: "string" },
                  due_on: { type: "string" }
                },
                required: %w[title details owner_id due_on]
              }
            }
          },
          required: %w[meeting minutes decisions actions]
        }
      )
    end
  end
end
