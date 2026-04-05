class MakeComplianceRulesSettingsDrivenAndAddAiProviderSettings < ActiveRecord::Migration[8.1]
  class AiSettingRecord < ActiveRecord::Base
    self.table_name = "ai_settings"
  end

  class ComplianceRequirementRecord < ActiveRecord::Base
    self.table_name = "compliance_requirements"
  end

  def up
    change_table :ai_settings, bulk: true do |t|
      t.string :provider_name, null: false, default: "openai"
      t.string :provider_model, null: false, default: "gpt-4o-mini"
      t.text :provider_api_key_ciphertext
      t.datetime :configured_at
    end

    backfill_ai_settings
    backfill_requirement_metadata
  end

  def down
    remove_column :ai_settings, :configured_at
    remove_column :ai_settings, :provider_api_key_ciphertext
    remove_column :ai_settings, :provider_model
    remove_column :ai_settings, :provider_name
  end

  private
    def backfill_ai_settings
      AiSettingRecord.find_each do |setting|
        setting.update_columns(
          provider_name: setting.provider_name.presence || "openai",
          provider_model: setting.provider_model.presence || "gpt-4o-mini"
        )
      end
    end

    def backfill_requirement_metadata
      requirement_updates = {
        "constitution_purpose_clause" => {
          "match_strategy" => "clause_mapping"
        },
        "constitution_meeting_rules" => {
          "match_strategy" => "clause_mapping"
        },
        "charitable_purpose_clause" => {
          "match_strategy" => "clause_mapping"
        },
        "conflicts_process_clause" => {
          "match_strategy" => "clause_mapping"
        },
        "chair_appointed" => {
          "canonical_kind" => "chair",
          "match_strategy" => "active_appointment"
        },
        "secretary_appointed" => {
          "canonical_kind" => "secretary",
          "match_strategy" => "active_appointment"
        },
        "treasurer_appointed" => {
          "canonical_kind" => "treasurer",
          "match_strategy" => "active_appointment"
        },
        "governance_review_current" => {
          "record_scope" => "governance_meeting",
          "match_strategy" => "recent_record",
          "cycle_setting" => "governance_review_cycle_months",
          "warning_setting" => "warning_threshold_days"
        }
      }

      requirement_updates.each do |code, metadata|
        requirement = ComplianceRequirementRecord.find_by(code:)
        next unless requirement

        requirement.update_columns(metadata_json: requirement.metadata_json.to_h.merge(metadata))
      end
    end
end
