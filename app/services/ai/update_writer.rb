module Ai
  class UpdateWriter < BaseAssistant
    def call(prompt:, template_name:, audience_label:, publication_label:)
      ensure_available!("drafting")

      client.generate_json(
        system_prompt: "You draft plain-language member updates for volunteer organisations. Keep the tone calm, clear, and practical. Do not include legal claims or hidden assumptions.",
        user_prompt: <<~PROMPT,
          Organisation: #{organization.settings_resolver.organization_display_name}
          Publication label: #{publication_label}
          Audience: #{audience_label}
          Template hint: #{template_name.presence || "No template selected"}

          What the update should cover:
          #{prompt}
        PROMPT
        schema_name: "update_writer",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            title: { type: "string" },
            subject: { type: "string" },
            body: { type: "string" }
          },
          required: %w[title subject body]
        }
      )
    end
  end
end
