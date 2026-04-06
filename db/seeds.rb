organization = Organization.find_or_create_by!(slug: "harbour-volunteers") do |record|
  record.name = "Harbour Volunteers"
  record.legal_name = "Harbour Volunteers Incorporated"
  record.timezone = "Pacific/Auckland"
  record.primary_contact_email = "admin@harbourvolunteers.org.nz"
  record.primary_contact_phone = "021 555 0199"
end

organization.update!(
  name: "Harbour Volunteers",
  legal_name: "Harbour Volunteers Incorporated",
  timezone: "Pacific/Auckland",
  primary_contact_email: "admin@harbourvolunteers.org.nz",
  primary_contact_phone: "021 555 0199"
)

communication_setting = organization.communication_setting || organization.build_communication_setting
communication_setting.update!(
  default_sender_name: "Harbour Volunteers",
  default_sender_email: "updates@harbourvolunteers.org.nz",
  default_reply_to_email: "committee@harbourvolunteers.org.nz",
  update_warning_threshold_days: 21
)

(organization.email_setting || organization.build_email_setting).update!(last_test_status: "never_run")
(organization.branding_setting || organization.build_branding_setting).update!(
  display_label: "Harbour Volunteers",
  short_label: "Harbour",
  publication_label: "Harbour bulletin"
)
(organization.integration_setting || organization.build_integration_setting).update!(
  xero_status: "not_configured",
  xero_notes: "Xero connection will be configured when finance coordination moves into scope.",
  zoom_status: "not_configured",
  zoom_notes: "Manual Zoom links can be attached to governance meetings right away.",
  teams_status: "not_configured",
  teams_notes: "Manual Teams links can be attached to governance meetings right away.",
  default_meeting_provider: "zoom",
  zoom_launch_enabled: true,
  teams_launch_enabled: true
)
(organization.ai_setting || organization.build_ai_setting).update!(
  enabled: false,
  drafting_enabled: false,
  summaries_enabled: false,
  analysis_enabled: false
)
(organization.compliance_setting || organization.build_compliance_setting).update!(
  governance_review_cycle_months: 12,
  warning_threshold_days: 30,
  incorporated_societies_pack_enabled: true,
  charities_pack_enabled: true
)
(organization.document_setting || organization.build_document_setting).update!(
  default_visibility: "committee_only"
)

DocumentType.ensure_defaults_for!(organization)
DocumentCategory.ensure_defaults_for!(organization)

membership_classes = [
  [ "Full Member", "full_member", "Voting member with full governance rights.", 10, true, true, true, true ],
  [ "Volunteer Member", "volunteer_member", "Active volunteer with standard participation rights.", 20, false, false, true, false ],
  [ "Associate Member", "associate_member", "Supporter or specialist contributor.", 30, false, false, true, false ]
]

membership_classes.each do |name, code, description, sort_order, voting_rights, eligible_for_office, receives_publications, system_default|
  record = organization.membership_classes.find_or_initialize_by(name:)
  record.update!(
    code:,
    description:,
    sort_order:,
    voting_rights:,
    eligible_for_office:,
    receives_publications:,
    system_default:,
    active: true
  )
end

[
  [ "Governance", "governance", "committee", "Committee and officer work.", true, 10 ],
  [ "Events", "events", "operations", "Planning and running public activities.", true, 20 ],
  [ "Fundraising", "fundraising", "working_group", "Donor drives and grant preparation.", true, 30 ]
].each do |name, code, kind, description, active, sort_order|
  group = organization.groups.find_or_initialize_by(name:)
  group.update!(
    code:,
    kind:,
    description:,
    active:,
    sort_order:
  )
end

OperationalRoleDefinition.ensure_defaults_for!(organization)

[
  [ "Chair", "chair", "chair", "governance", true, true, true, 10 ],
  [ "President", "president", "chair", "governance", true, true, true, 15 ],
  [ "Secretary", "secretary", "secretary", "governance", true, true, true, 20 ],
  [ "Treasurer", "treasurer", "treasurer", "governance", true, true, true, 30 ],
  [ "Committee Member", "committee_member", "committee_member", "governance", false, false, true, 40 ],
  [ "Volunteer Coordinator", "volunteer_coordinator", "operations_manager", "operations", false, false, true, 50 ],
  [ "Administrator", "administrator", "administrator", "local", false, false, true, 60 ]
].each do |name, code, canonical_kind, category, officer_role, elected, appointable, sort_order|
  role_definition = organization.role_definitions.find_or_initialize_by(name:)
  role_definition.update!(
    code:,
    canonical_kind:,
    category:,
    description: "#{name} role",
    officer_role:,
    elected:,
    appointable:,
    sort_order:,
    active: true
  )
end

[
  [
    "AGM notice",
    "agm-notice",
    "agm_notice",
    "Notice of Annual General Meeting",
    "We are writing to give formal notice of the upcoming Annual General Meeting.\n\nPlease review the agenda, confirm your availability, and send any motions or apologies to the secretary before the stated deadline.\n\nThank you for helping us keep the governance calendar on track.",
    10
  ],
  [
    "Volunteer callout",
    "volunteer-callout",
    "volunteer_callout",
    "Volunteer callout for upcoming activities",
    "We need volunteer support for the next round of activities.\n\nPlease reply if you can help, note any availability constraints, and share this with the relevant group members if needed.\n\nWe appreciate the practical help that keeps the programme running.",
    20
  ],
  [
    "Committee update",
    "committee-update",
    "committee_update",
    "Committee update",
    "Here is the latest update from the organisation.\n\nWe have included the key decisions, upcoming dates, and any actions members should keep in view over the next few weeks.\n\nPlease get in touch if you need more context.",
    30
  ]
].each do |name, slug, kind, subject, body, sort_order|
  template = organization.communication_templates.find_or_initialize_by(slug:)
  template.update!(
    name:,
    kind:,
    subject:,
    body:,
    active: true,
    sort_order:
  )
end

chair_user = User.find_or_initialize_by(email: "chair@harbourvolunteers.org.nz")
chair_user.update!(
  name: "Mere Rangi",
  password: "password123",
  password_confirmation: "password123",
  active: true
)

chair = organization.members.find_or_initialize_by(email: "chair@harbourvolunteers.org.nz")
chair.update!(
  user: chair_user,
  first_name: "Mere",
  last_name: "Rangi",
  phone: "021 555 0101",
  status: "active",
  password: "password123",
  password_confirmation: "password123",
  notes: "Seeded administrator account for local development."
)

chair_membership = chair_user.organization_memberships.find_or_initialize_by(organization: organization)
chair_membership.update!(
  member: chair,
  role: "org_admin",
  active: true,
  invited_at: chair_membership.invited_at || Time.current,
  accepted_at: chair_membership.accepted_at || Time.current
)

chair.assign_membership_class!(organization.membership_classes.find_by!(name: "Full Member").id)
chair.sync_group_memberships!([ organization.groups.find_by!(name: "Governance").id ])
chair.sync_role_assignments!([ organization.role_definitions.find_by!(name: "Administrator").id ])
chair.sync_officer_appointments!([ organization.role_definitions.find_by!(name: "Chair").id ])

volunteer_user = User.find_or_initialize_by(email: "volunteer@harbourvolunteers.org.nz")
volunteer_user.update!(
  name: "Aroha Ngata",
  password: "password123",
  password_confirmation: "password123",
  active: true
)

volunteer = organization.members.find_or_initialize_by(email: "volunteer@harbourvolunteers.org.nz")
volunteer.update!(
  user: volunteer_user,
  first_name: "Aroha",
  last_name: "Ngata",
  phone: "021 555 0102",
  status: "active",
  password: "password123",
  password_confirmation: "password123",
  notes: "Seeded volunteer account for roster and compliance demonstrations."
)

volunteer_membership = volunteer_user.organization_memberships.find_or_initialize_by(organization: organization)
volunteer_membership.update!(
  member: volunteer,
  role: "member",
  active: true,
  invited_at: volunteer_membership.invited_at || Time.current,
  accepted_at: volunteer_membership.accepted_at || Time.current
)

volunteer.assign_membership_class!(organization.membership_classes.find_by!(name: "Volunteer Member").id)
volunteer.sync_group_memberships!([ organization.groups.find_by!(name: "Events").id ])

meeting = organization.meetings.find_or_create_by!(title: "April Committee Meeting", held_on: Date.current) do |record|
  record.location = "Clubrooms"
  record.status = "scheduled"
  record.notes = "Initial seeded meeting"
end

meeting.meeting_link&.destroy
meeting.create_meeting_link!(
  organization: organization,
  created_by: chair,
  provider: "zoom",
  title: "April governance call",
  join_url: "https://zoom.us/j/1234567890",
  host_url: "https://zoom.us/s/1234567890?zak=host",
  external_meeting_id: "1234567890",
  starts_at: meeting.held_on.in_time_zone(organization.timezone).change(hour: 19),
  ends_at: meeting.held_on.in_time_zone(organization.timezone).change(hour: 20, min: 30),
  status: "active"
)

decision = organization.decisions.find_or_create_by!(title: "Confirm AGM preparation timeline") do |record|
  record.meeting = meeting
  record.creator = chair
  record.summary = "Confirm the prep schedule, assign owners, and agree the communications timeline."
  record.status = "draft"
  record.proposed_on = Date.current
end

decision.sync_approvers!([ chair.id ])

organization.action_items.find_or_create_by!(title: "Draft AGM notice") do |record|
  record.meeting = meeting
  record.decision = decision
  record.owner = chair
  record.details = "Prepare the formal notice, circulate the draft, and confirm the send date."
  record.status = "open"
  record.due_on = Date.current + 7.days
end

running_day = organization.operational_events.find_or_create_by!(title: "Sunday running day") do |record|
  record.event_type = "running_day"
  record.starts_at = 7.days.from_now.change(hour: 8, min: 0)
  record.ends_at = 7.days.from_now.change(hour: 13, min: 0)
  record.status = "active"
  record.group = organization.groups.find_by!(name: "Events")
  record.notes = "Seeded operational event for availability, assignment, and reminder workflows."
end

{
  "Duty coordinator" => 1,
  "Sign-on desk" => 1,
  "Marshal" => 2
}.each do |role_name, required_count|
  running_day.operational_requirements.find_or_create_by!(
    operational_role_definition: organization.operational_role_definitions.find_by!(name: role_name)
  ) do |record|
    record.required_count = required_count
  end
end

running_day.availability_responses.find_or_create_by!(member: chair) do |record|
  record.status = "available"
  record.notes = "Can cover the full event."
  record.responded_at = Time.current
end

running_day.availability_responses.find_or_create_by!(member: volunteer) do |record|
  record.status = "available"
  record.notes = "Available after 9am."
  record.responded_at = Time.current
end

running_day.roster_assignments.find_or_create_by!(
  operational_role_definition: organization.operational_role_definitions.find_by!(name: "Duty coordinator"),
  member: chair
) do |record|
  record.status = "accepted"
  record.assigned_at = Time.current
  record.responded_at = Time.current
  record.note = "Seeded confirmed assignment."
end

constitution_text = <<~TEXT
  1. Purpose
  Harbour Volunteers exists to support community activities, volunteer participation, and good governance for the benefit of the wider harbour district.

  2. Membership
  The organisation may admit members, keep a register, and set membership classes through its approved rules and governance decisions.

  3. Meetings
  The committee may call meetings, the organisation must hold an annual general meeting, and meeting procedures must be recorded in the constitution and meeting minutes.

  4. Officers
  The organisation must appoint a chair, secretary, and treasurer or their local equivalents to oversee governance and administration.

  5. Conflicts of interest
  Members and officers must disclose conflicts of interest and step back from decisions where a conflict applies.
TEXT

constitution_document = organization.constitution_documents.find_or_initialize_by(version_label: "2026 constitution")
constitution_document.effective_on = Date.new(2026, 1, 1)
unless constitution_document.document.attached?
  constitution_document.document.attach(
    io: StringIO.new(constitution_text),
    filename: "harbour-volunteers-constitution.txt",
    content_type: "text/plain"
  )
end
constitution_document.save!
constitution_document.extract_clauses! unless constitution_document.extracted?

proposed_rule_set = organization.governance_rule_sets.where(constitution_document: constitution_document).latest.first || GovernanceRuleSet.derive_for!(constitution_document)
proposed_rule_set.confirm_and_activate! unless organization.active_governance_rule_set.present?

{
  "1" => "constitution_purpose_clause",
  "3" => "constitution_meeting_rules",
  "4" => "chair_appointed",
  "5" => "conflicts_process_clause"
}.each do |clause_number, requirement_code|
  clause = constitution_document.constitution_clauses.find_by!(clause_number:)
  requirement = ComplianceRequirement.find_by!(code: requirement_code)

  clause.clause_mappings.find_or_create_by!(compliance_requirement: requirement) do |record|
    record.status = "aligned"
    record.rationale = "Seeded reviewed mapping for local development."
    record.reviewed_by = chair
    record.reviewed_at = Time.current
  end
end

ComplianceFinding.refresh_for!(organization)

organization.registered_office_records.find_or_create_by!(effective_on: Date.new(2026, 1, 1)) do |record|
  record.address = "12 Wharf Road\nAuckland 1010"
  record.created_by = chair
end

organization.contact_person_records.find_or_create_by!(effective_on: Date.new(2026, 1, 1), email: secretary.email) do |record|
  record.member = secretary
  record.full_name = secretary.name
  record.phone = secretary.phone
  record.address = "12 Wharf Road\nAuckland 1010"
  record.created_by = chair
end

dispute = organization.disputes.find_or_create_by!(title: "Volunteer conduct concern") do |record|
  record.summary = "Seeded statutory dispute record with procedural steps and a pending response."
  record.status = "open"
  record.created_by = chair
  record.opened_at = 2.days.ago
end

dispute.dispute_parties.find_or_create_by!(role_in_dispute: "complainant", party: volunteer)
dispute.dispute_steps.find_or_create_by!(title: "Notice sent") do |record|
  record.step_type = "notice_sent"
  record.description = "Written notice sent to the affected member."
  record.due_on = Date.current + 5.days
  record.status = "awaiting_response"
  record.created_by = chair
end

disclosure = organization.interest_disclosures.find_or_create_by!(title: "Printer supplier connection") do |record|
  record.member = chair
  record.description = "Family member works for the AGM printer."
  record.interest_type = "family"
  record.disclosed_on = Date.current
  record.active = true
  record.notes = "Must not vote on the supplier decision."
end

disclosure.interest_register_entries.find_or_create_by!(related: decision) do |record|
  record.organization = organization
  record.action_taken = "Declared interest and left the room before supplier discussion."
  record.recusal_required = true
  record.recusal_recorded = true
end

societies_filing = organization.regulatory_filings.find_or_create_by!(filing_type: "incorporated_societies_return", period_start: Date.new(2025, 4, 1), period_end: Date.new(2026, 3, 31)) do |record|
  record.due_on = Date.current + 14.days
  record.status = "due"
  record.reference_number = "IS-2026-001"
  record.notes = "Seeded incorporated societies annual filing tracker."
end

societies_filing.annual_return_record || societies_filing.create_annual_return_record!(
  organization: organization,
  period_start: societies_filing.period_start,
  period_end: societies_filing.period_end,
  due_on: societies_filing.due_on,
  status: "in_progress",
  notes: "Draft annual return in progress."
)

societies_filing.financial_statement_record || societies_filing.create_financial_statement_record!(
  organization: organization,
  period_start: societies_filing.period_start,
  period_end: societies_filing.period_end,
  status: "in_progress",
  notes: "Financial statements pack being assembled."
)

chair_appointment = organization.officer_appointments.find_by(role_definition: organization.role_definitions.find_by!(canonical_kind: "chair"), member: chair)
if chair_appointment.present?
  chair_appointment.update!(
    consent_on: Date.new(2026, 1, 2),
    qualification_certified_on: Date.new(2026, 1, 3),
    disqualification_checked_on: Date.new(2026, 1, 3),
    qualification_status: "eligible",
    status: "active"
  )
end

secretary_appointment = organization.officer_appointments.find_by(role_definition: organization.role_definitions.find_by!(canonical_kind: "secretary"), member: secretary)
if secretary_appointment.present?
  secretary_appointment.update!(
    consent_on: Date.new(2026, 1, 2),
    qualification_certified_on: Date.new(2026, 1, 3),
    disqualification_checked_on: Date.new(2026, 1, 3),
    qualification_status: "eligible",
    status: "active"
  )
end

ComplianceFinding.refresh_for!(organization)

puts "Seeded #{organization.name}"
puts "Sign in with chair@harbourvolunteers.org.nz / password123"
