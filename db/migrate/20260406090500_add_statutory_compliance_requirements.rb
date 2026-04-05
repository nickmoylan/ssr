class AddStatutoryComplianceRequirements < ActiveRecord::Migration[8.1]
  class ComplianceFrameworkRecord < ActiveRecord::Base
    self.table_name = "compliance_frameworks"
  end

  class ComplianceRequirementRecord < ActiveRecord::Base
    self.table_name = "compliance_requirements"
  end

  REQUIREMENTS = {
    "incorporated_societies_nz" => [
      {
        code: "disputes_process_clause",
        title: "Constitution explains dispute and natural justice procedures",
        description: "The constitution should explain how disputes, complaints, and natural justice steps are handled.",
        category: "disputes",
        severity: "high",
        evidence_type: "constitution_clause",
        metadata_json: { keywords: [ "dispute", "complaint", "natural justice", "procedure" ] },
        sort_order: 70
      },
      {
        code: "registered_office_current",
        title: "Current registered office is recorded",
        description: "A current registered office should be recorded with effective dates.",
        category: "records",
        severity: "high",
        evidence_type: "system_record",
        metadata_json: { match_strategy: "current_registered_office" },
        sort_order: 80
      },
      {
        code: "contact_person_current",
        title: "Current contact person is recorded",
        description: "A current contact person should be recorded with contact details and effective dates.",
        category: "records",
        severity: "high",
        evidence_type: "system_record",
        metadata_json: { match_strategy: "current_contact_person" },
        sort_order: 90
      },
      {
        code: "incorporated_societies_return_current",
        title: "Incorporated societies annual return is tracked",
        description: "The current incorporated societies annual return obligation should be tracked with due dates and status.",
        category: "filings",
        severity: "high",
        evidence_type: "system_record",
        metadata_json: { match_strategy: "regulatory_filing", filing_type: "incorporated_societies_return" },
        sort_order: 100
      },
      {
        code: "officer_consent_current",
        title: "Active officers have recorded consent",
        description: "Active officer appointments should record officer consent.",
        category: "officers",
        severity: "high",
        evidence_type: "system_record",
        metadata_json: { match_strategy: "officer_consent" },
        sort_order: 110
      },
      {
        code: "officer_qualification_current",
        title: "Active officers have recorded qualification checks",
        description: "Active officer appointments should record qualification and disqualification checks.",
        category: "officers",
        severity: "high",
        evidence_type: "system_record",
        metadata_json: { match_strategy: "officer_qualification" },
        sort_order: 120
      }
    ],
    "charities_services_nz" => [
      {
        code: "charities_return_current",
        title: "Charities annual return is tracked",
        description: "The current charities annual return obligation should be tracked with due dates and status.",
        category: "filings",
        severity: "high",
        evidence_type: "system_record",
        metadata_json: { match_strategy: "regulatory_filing", filing_type: "charities_return" },
        sort_order: 30
      },
      {
        code: "financial_statements_current",
        title: "Financial statements are tracked",
        description: "Financial statement preparation, review, and filing state should be tracked.",
        category: "filings",
        severity: "high",
        evidence_type: "system_record",
        metadata_json: { match_strategy: "financial_statements" },
        sort_order: 40
      }
    ]
  }.freeze

  def up
    REQUIREMENTS.each do |framework_slug, requirements|
      framework = ComplianceFrameworkRecord.find_by!(slug: framework_slug)

      requirements.each do |attributes|
        requirement = ComplianceRequirementRecord.find_or_initialize_by(framework_id: framework.id, code: attributes[:code])
        requirement.update!(
          attributes.merge(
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
    REQUIREMENTS.each_value do |requirements|
      ComplianceRequirementRecord.where(code: requirements.map { |requirement| requirement[:code] }).delete_all
    end
  end
end
