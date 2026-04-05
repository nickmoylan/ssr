class SeedComplianceFrameworksAndRequirements < ActiveRecord::Migration[8.1]
  class ComplianceFrameworkRecord < ActiveRecord::Base
    self.table_name = "compliance_frameworks"
  end

  class ComplianceRequirementRecord < ActiveRecord::Base
    self.table_name = "compliance_requirements"
  end

  FRAMEWORKS = [
    {
      slug: "incorporated_societies_nz",
      name: "Incorporated societies core",
      version: "2022",
      jurisdiction: "New Zealand",
      requirements: [
        {
          code: "constitution_purpose_clause",
          title: "Constitution states the organisation's purpose",
          description: "The constitution should clearly state the organisation's purpose or objects.",
          category: "constitution",
          severity: "high",
          evidence_type: "constitution_clause",
          rule_key: "constitution_clause_required",
          metadata_json: { keywords: [ "purpose", "objects" ] },
          sort_order: 10
        },
        {
          code: "constitution_meeting_rules",
          title: "Constitution explains meeting rules",
          description: "The constitution should explain how members or the committee call and run meetings.",
          category: "governance",
          severity: "medium",
          evidence_type: "constitution_clause",
          rule_key: "constitution_clause_required",
          metadata_json: { keywords: [ "meeting", "annual general meeting", "committee" ] },
          sort_order: 20
        },
        {
          code: "chair_appointed",
          title: "Chair or equivalent officer is appointed",
          description: "An active chair or equivalent role should be recorded.",
          category: "officers",
          severity: "high",
          evidence_type: "governance_role",
          rule_key: "required_officer_role_present",
          metadata_json: { canonical_kind: "chair" },
          sort_order: 30
        },
        {
          code: "secretary_appointed",
          title: "Secretary is appointed",
          description: "An active secretary should be recorded.",
          category: "officers",
          severity: "high",
          evidence_type: "governance_role",
          rule_key: "required_officer_role_present",
          metadata_json: { canonical_kind: "secretary" },
          sort_order: 40
        },
        {
          code: "treasurer_appointed",
          title: "Treasurer is appointed",
          description: "An active treasurer should be recorded.",
          category: "officers",
          severity: "high",
          evidence_type: "governance_role",
          rule_key: "required_officer_role_present",
          metadata_json: { canonical_kind: "treasurer" },
          sort_order: 50
        },
        {
          code: "governance_review_current",
          title: "Recent governance meeting is recorded",
          description: "A governance meeting should be recorded within the review cycle set in settings.",
          category: "governance",
          severity: "medium",
          evidence_type: "meeting_record",
          rule_key: "governance_review_current",
          metadata_json: {},
          sort_order: 60
        }
      ]
    },
    {
      slug: "charities_services_nz",
      name: "Charities services core",
      version: "2024",
      jurisdiction: "New Zealand",
      requirements: [
        {
          code: "charitable_purpose_clause",
          title: "Constitution describes the charitable purpose",
          description: "The constitution should describe the purpose the organisation exists to serve.",
          category: "constitution",
          severity: "high",
          evidence_type: "constitution_clause",
          rule_key: "constitution_clause_required",
          metadata_json: { keywords: [ "charitable", "purpose", "objects" ] },
          sort_order: 10
        },
        {
          code: "conflicts_process_clause",
          title: "Constitution addresses conflicts of interest",
          description: "The constitution should explain how conflicts or interests are disclosed and handled.",
          category: "governance",
          severity: "medium",
          evidence_type: "constitution_clause",
          rule_key: "constitution_clause_required",
          metadata_json: { keywords: [ "conflict", "interest", "disclosure" ] },
          sort_order: 20
        }
      ]
    }
  ].freeze

  def up
    FRAMEWORKS.each do |framework_attributes|
      framework = ComplianceFrameworkRecord.find_or_initialize_by(slug: framework_attributes[:slug])
      framework.update!(
        name: framework_attributes[:name],
        version: framework_attributes[:version],
        jurisdiction: framework_attributes[:jurisdiction],
        active: true,
        created_at: framework.created_at || Time.current,
        updated_at: Time.current
      )

      framework_attributes[:requirements].each do |requirement_attributes|
        requirement = ComplianceRequirementRecord.find_or_initialize_by(
          framework_id: framework.id,
          code: requirement_attributes[:code]
        )
        requirement.update!(
          requirement_attributes.except(:code).merge(
            code: requirement_attributes[:code],
            framework_id: framework.id,
            active: true,
            created_at: requirement.created_at || Time.current,
            updated_at: Time.current
          )
        )
      end
    end
  end

  def down
    ComplianceRequirementRecord.delete_all
    ComplianceFrameworkRecord.delete_all
  end
end
