class CreateSaasAuthAndGovernanceRuleEngine < ActiveRecord::Migration[8.1]
  class MigrationUser < ApplicationRecord
    self.table_name = "users"

    has_many :organization_memberships,
      class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationOrganizationMembership",
      foreign_key: :user_id,
      dependent: :delete_all
  end

  class MigrationOrganizationMembership < ApplicationRecord
    self.table_name = "organization_memberships"

    belongs_to :user, class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationUser"
    belongs_to :organization, class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationOrganization"
    belongs_to :member, class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationMember", optional: true
  end

  class MigrationMember < ApplicationRecord
    self.table_name = "members"

    belongs_to :organization, class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationOrganization"
  end

  class MigrationOrganization < ApplicationRecord
    self.table_name = "organizations"

    has_many :members, class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationMember", foreign_key: :organization_id
    has_many :governance_rule_sets,
      class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationGovernanceRuleSet",
      foreign_key: :organization_id

    has_one :compliance_setting,
      class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationComplianceSetting",
      foreign_key: :organization_id

    has_many :constitution_documents,
      class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationConstitutionDocument",
      foreign_key: :organization_id
  end

  class MigrationComplianceSetting < ApplicationRecord
    self.table_name = "compliance_settings"
  end

  class MigrationConstitutionDocument < ApplicationRecord
    self.table_name = "constitution_documents"

    has_many :constitution_clauses,
      class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationConstitutionClause",
      foreign_key: :constitution_document_id
  end

  class MigrationConstitutionClause < ApplicationRecord
    self.table_name = "constitution_clauses"
  end

  class MigrationGovernanceRuleSet < ApplicationRecord
    self.table_name = "governance_rule_sets"

    has_many :governance_rules,
      class_name: "CreateSaasAuthAndGovernanceRuleEngine::MigrationGovernanceRule",
      foreign_key: :governance_rule_set_id,
      dependent: :delete_all
  end

  class MigrationGovernanceRule < ApplicationRecord
    self.table_name = "governance_rules"
  end

  def up
    create_table :users do |t|
      t.string :email, null: false
      t.string :name, null: false
      t.string :password_digest, null: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :users, "lower(email)", unique: true, name: "index_users_on_lower_email"

    create_table :organization_memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :organization, null: false, foreign_key: true
      t.references :member, foreign_key: true
      t.string :role, null: false, default: "member"
      t.boolean :active, null: false, default: true
      t.datetime :invited_at
      t.datetime :accepted_at
      t.timestamps
    end
    add_index :organization_memberships, [ :user_id, :organization_id ], unique: true, name: "index_org_memberships_on_user_and_org"

    add_reference :members, :user, foreign_key: true

    create_table :governance_rule_sets do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :constitution_document, foreign_key: true
      t.string :version_label, null: false
      t.boolean :active, null: false, default: false
      t.date :derived_on, null: false
      t.timestamps
    end
    add_index :governance_rule_sets, [ :organization_id, :active ], name: "index_governance_rule_sets_on_org_and_active"

    create_table :governance_rules do |t|
      t.references :governance_rule_set, null: false, foreign_key: true
      t.string :rule_type, null: false
      t.string :code, null: false
      t.string :title, null: false
      t.jsonb :value_json, null: false, default: {}
      t.references :source_clause, foreign_key: { to_table: :constitution_clauses }
      t.decimal :confidence, precision: 4, scale: 2
      t.string :status, null: false, default: "proposed"
      t.timestamps
    end
    add_index :governance_rules, [ :governance_rule_set_id, :rule_type, :code ], unique: true, name: "index_governance_rules_on_set_type_code"

    backfill_users_and_memberships!
    backfill_active_rule_sets!
  end

  def down
    remove_reference :members, :user, foreign_key: true
    drop_table :governance_rules
    drop_table :governance_rule_sets
    drop_table :organization_memberships
    drop_table :users
  end

  private
    def backfill_users_and_memberships!
      MigrationMember.reset_column_information

      MigrationOrganization.find_each do |organization|
        organization.members.find_each do |member|
          user = MigrationUser.find_or_initialize_by(email: member.email.to_s.downcase)
          user.name = [ member.first_name, member.last_name ].compact.join(" ").presence || member.email
          user.password_digest = member.password_digest.presence || BCrypt::Password.create(SecureRandom.hex(12))
          user.active ||= member.status == "active"
          user.save!

          MigrationOrganizationMembership.find_or_create_by!(user:, organization:) do |membership|
            membership.member = member
            membership.role = inferred_role_for(member)
            membership.active = member.status == "active"
            membership.invited_at = member.created_at || Time.current
            membership.accepted_at = member.status == "active" ? (member.created_at || Time.current) : nil
          end

          member.update_columns(user_id: user.id)
        end
      end
    end

    def inferred_role_for(member)
      notes = member.notes.to_s.downcase
      return "org_admin" if notes.include?("administrator")
      return "president" if notes.include?("chair") || notes.include?("president")
      return "secretary" if notes.include?("secretary")
      return "treasurer" if notes.include?("treasurer")

      "member"
    end

    def backfill_active_rule_sets!
      MigrationOrganization.find_each do |organization|
        next if organization.governance_rule_sets.exists?

        settings = organization.compliance_setting
        constitution_document = organization.constitution_documents.order(effective_on: :desc, created_at: :desc).first
        rule_set = organization.governance_rule_sets.create!(
          constitution_document_id: constitution_document&.id,
          version_label: constitution_document&.version_label.presence || "Imported defaults",
          active: true,
          derived_on: Date.current
        )

        create_default_rules_for(rule_set, organization:, settings:, constitution_document:)
      end
    end

    def create_default_rules_for(rule_set, organization:, settings:, constitution_document:)
      clause_lookup = constitution_document&.constitution_clauses&.index_by { |clause| clause.clause_number.to_s }

      [
        [ "meeting_type", "committee", "Committee meeting", { label: "Committee meeting", meeting_kind: "committee", default: true } ],
        [ "meeting_type", "agm", "Annual general meeting", { label: "Annual general meeting", meeting_kind: "agm" } ],
        [ "meeting_type", "general", "General meeting", { label: "General meeting", meeting_kind: "general" } ],
        [ "meeting_type", "special_general", "Special general meeting", { label: "Special general meeting", meeting_kind: "special_general" } ],
        [ "meeting_type", "subcommittee", "Subcommittee meeting", { label: "Subcommittee meeting", meeting_kind: "subcommittee" } ],
        [ "quorum_rule", "committee", "Committee quorum", { meeting_kind: "committee", count: settings&.committee_quorum_count || 3 } ],
        [ "quorum_rule", "agm", "Annual general meeting quorum", { meeting_kind: "agm", count: settings&.general_meeting_quorum_count || 10 } ],
        [ "quorum_rule", "general", "General meeting quorum", { meeting_kind: "general", count: settings&.general_meeting_quorum_count || 10 } ],
        [ "proxy_rule", "general_meetings", "Proxy voting at general meetings", { meeting_kinds: %w[agm general special_general], allowed: true } ],
        [ "membership_rule", "voting_financial_required", "Voting requires financial standing", { right_code: "voting", financial_required: settings&.financial_membership_required_for_voting? != false } ],
        [ "membership_rule", "office_financial_required", "Office requires financial standing", { right_code: "office", financial_required: settings&.financial_membership_required_for_office? != false } ],
        [ "meeting_frequency_rule", "committee", "Committee meeting cadence", { meeting_kind: "committee", frequency_days: settings&.committee_meeting_frequency_days || 30 } ],
        [ "agenda_requirement", "agm_annual_report", "Attach the annual report", { meeting_kind: "agm", requirement_code: "annual_report", required: true, document_type_code: "annual_report" } ],
        [ "agenda_requirement", "agm_financial_statements", "Attach the financial statements", { meeting_kind: "agm", requirement_code: "financial_statements", required: true, document_type_code: "financial_report" } ],
        [ "agenda_requirement", "agm_conflicts_summary", "Generate the conflicts summary", { meeting_kind: "agm", requirement_code: "conflicts_summary", required: true } ],
        [ "officer_requirement", "required_officers", "Core officers", { required_roles: %w[president secretary treasurer] } ],
        [ "decision_escalation_rule", "general_meeting", "Escalate major constitutional decisions", { escalation_target: "general_meeting" } ],
        [ "filing_rule", "annual_return", "Annual return due each reporting cycle", { filing_type: "annual_return" } ],
        [ "filing_rule", "financial_statements", "Financial statements due each reporting cycle", { filing_type: "financial_statements" } ],
        [ "information_request_rule", "member_information_requests", "Members can request information", { response_required: true } ],
        [ "dispute_rule", "natural_justice", "Disputes require notice and a fair process", { required_steps: %w[notice_sent response_received decision_recorded] } ]
      ].each do |rule_type, code, title, value_json|
        rule_set.governance_rules.create!(
          rule_type:,
          code:,
          title:,
          value_json:,
          source_clause_id: clause_lookup&.values&.first&.id,
          confidence: 0.65,
          status: "confirmed"
        )
      end
    end
end
