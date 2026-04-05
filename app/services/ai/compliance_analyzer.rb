module Ai
  class ComplianceAnalyzer < BaseAssistant
    def call(organization:)
      ensure_available!("analysis")

      findings = organization.compliance_findings.ordered.map do |finding|
        {
          requirement_id: finding.compliance_requirement_id,
          title: finding.compliance_requirement.title,
          current_status: finding.status,
          evidence: finding.evidence,
          summary: finding.summary
        }
      end

      client.generate_json(
        system_prompt: "You review existing compliance findings and suggest clearer summaries and recommendations. Stay practical, avoid legal certainty, and work only from the evidence shown.",
        user_prompt: <<~PROMPT,
          Current findings:
          #{JSON.pretty_generate(findings)}
        PROMPT
        schema_name: "compliance_analyzer",
        schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            findings: {
              type: "array",
              items: {
                type: "object",
                additionalProperties: false,
                properties: {
                  requirement_id: { type: "integer" },
                  status: { type: "string", enum: ComplianceFinding::STATUSES },
                  summary: { type: "string" },
                  recommendation: { type: "string" }
                },
                required: %w[requirement_id status summary recommendation]
              }
            }
          },
          required: [ "findings" ]
        }
      )
    end
  end
end
