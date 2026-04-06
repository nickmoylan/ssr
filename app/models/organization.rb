class Organization < ApplicationRecord
  has_many :organization_memberships, dependent: :destroy
  has_many :users, through: :organization_memberships
  has_many :members, dependent: :destroy
  has_many :membership_classes, dependent: :destroy
  has_many :memberships, dependent: :destroy
  has_many :groups, dependent: :destroy
  has_many :group_memberships, dependent: :destroy
  has_many :role_definitions, dependent: :destroy
  has_many :role_assignments, dependent: :destroy
  has_many :officer_appointments, dependent: :destroy
  has_many :meetings, dependent: :destroy
  has_many :agenda_items, through: :meetings
  has_many :meeting_attendances, dependent: :destroy
  has_many :agm_checklists, through: :meetings
  has_many :decisions, dependent: :destroy
  has_many :decision_approvals, dependent: :destroy
  has_many :action_items, dependent: :destroy
  has_many :minute_entries, dependent: :destroy
  has_many :communication_templates, dependent: :destroy
  has_many :updates, dependent: :destroy
  has_many :update_audiences, dependent: :destroy
  has_many :update_deliveries, dependent: :destroy
  has_many :meeting_links, dependent: :destroy
  has_many :constitution_documents, dependent: :destroy
  has_many :constitution_clauses, through: :constitution_documents
  has_many :compliance_findings, dependent: :destroy
  has_many :compliance_actions, dependent: :destroy
  has_many :disputes, dependent: :destroy
  has_many :interest_disclosures, dependent: :destroy
  has_many :interest_register_entries, dependent: :destroy
  has_many :registered_office_records, dependent: :destroy
  has_many :contact_person_records, dependent: :destroy
  has_many :regulatory_filings, dependent: :destroy
  has_many :financial_statement_records, dependent: :destroy
  has_many :annual_return_records, dependent: :destroy
  has_many :information_requests, dependent: :destroy
  has_many :capture_sessions, dependent: :destroy
  has_many :meeting_inputs, dependent: :destroy
  has_many :meeting_recordings, dependent: :destroy
  has_many :meeting_transcripts, dependent: :destroy
  has_many :minute_records, dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :ai_runs, dependent: :destroy
  has_many :xero_connections, dependent: :destroy
  has_many :finance_snapshots, dependent: :destroy
  has_many :finance_references, dependent: :destroy
  has_many :governance_rule_sets, dependent: :destroy
  has_many :governance_rules, through: :governance_rule_sets
  has_one :document_setting, dependent: :destroy
  has_many :document_types, dependent: :destroy
  has_many :document_categories, dependent: :destroy
  has_many :documents, dependent: :destroy
  has_many :document_versions, through: :documents
  has_many :document_links, through: :documents
  has_many :document_conversions, dependent: :destroy
  has_one :communication_setting, dependent: :destroy
  has_one :email_setting, dependent: :destroy
  has_one :branding_setting, dependent: :destroy
  has_one :integration_setting, dependent: :destroy
  has_one :ai_setting, dependent: :destroy
  has_one :compliance_setting, dependent: :destroy
  has_many :system_errors, dependent: :destroy
  has_many :operational_role_definitions, dependent: :destroy
  has_many :operational_events, dependent: :destroy

  validates :name, :slug, :timezone, presence: true
  validates :slug, uniqueness: true

  after_create_commit :ensure_default_workspace_setup!

  def missing_governance_roles
    settings_resolver.missing_governance_role_definitions
  end

  def last_sent_update
    updates.sent_by_email.order(published_at: :desc).first
  end

  def latest_constitution_document
    constitution_documents.reverse_chronologically.first
  end

  def active_constitution_document
    active_governance_rule_set&.constitution_document
  end

  def pending_constitution_document
    latest_document = latest_constitution_document
    return if latest_document.blank? || latest_document == active_constitution_document

    latest_document
  end

  def active_governance_rule_set
    governance_rule_sets.active_only.latest.first
  end

  def latest_proposed_governance_rule_set
    governance_rule_sets.where(active: false).latest.first
  end

  def current_registered_office_record
    registered_office_records.current.first
  end

  def current_contact_person_records
    contact_person_records.current
  end

  def current_contact_person
    current_contact_person_records.first
  end

  def statutory_notice_recipients
    [
      primary_contact_email,
      current_contact_person_records.pluck(:email),
      officer_appointments.active.includes(:member).map { |appointment| appointment.member.email }
    ].flatten.compact_blank.uniq
  end

  def governance_notification_recipients
    recipients = organization_memberships.active.accepted.includes(:member).select(&:governance_actor?).map(&:member).compact
    recipients = members.active_committee.to_a if recipients.empty?
    recipients = members.active_officers.to_a if recipients.empty?
    recipients = members.active.alphabetically.limit(5).to_a if recipients.empty?
    recipients
  end

  def unfinancial_members
    members.where(financial_status: "unfinancial")
  end

  def update_stale?(window_days: settings_resolver.update_warning_threshold_days)
    last_sent_update.blank? || last_sent_update.published_at < window_days.days.ago
  end

  def settings_resolver
    Organization::OrganizationSettingsResolver.new(self)
  end

  private
    def ensure_default_workspace_setup!
      MembershipClass.ensure_defaults_for!(self)
      RoleDefinition.ensure_defaults_for!(self)
      Group.ensure_defaults_for!(self)
      OperationalRoleDefinition.ensure_defaults_for!(self)
      (document_setting || build_document_setting).save! unless document_setting&.persisted?
      DocumentType.ensure_defaults_for!(self)
      DocumentCategory.ensure_defaults_for!(self)
    end
end
