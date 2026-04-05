module Ai
  class ConstitutionMapper < BaseAssistant
    def call(constitution_document:)
      ensure_available!("analysis")

      requirements = ComplianceRequirement.for_organization(organization).map do |requirement|
        {
          id: requirement.id,
          code: requirement.code,
          title: requirement.title,
          description: requirement.description
        }
      end

      clauses = constitution_document.constitution_clauses.ordered.map do |clause|
        {
          clause_number: clause.clause_number,
          heading: clause.heading,
          body: clause.body.truncate(600)
        }
      end

      client.generate_json(
        system_prompt: "You suggest constitution-to-requirement mappings for a volunteer organisation. Be conservative. If coverage is unclear, say unclear. Do not invent clause numbers.",
        user_prompt: <<~PROMPT,
          Requirements:
          #{JSON.pretty_generate(requirements)}

          Constitution clauses:
          #{JSON.pretty_generate(clauses)}
        PROMPT
        schema_name: "constitution_mapper",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            mappings: {
              type: "array",
              items: {
                type: "object",
                additionalProperties: false,
                properties: {
                  requirement_id: { type: "integer" },
                  clause_number: { type: "string" },
                  status: { type: "string", enum: ClauseMapping::STATUSES },
                  rationale: { type: "string" }
                },
                required: %w[requirement_id clause_number status rationale]
              }
            }
          },
          required: [ "mappings" ]
        }
      )
    end
  end
end
