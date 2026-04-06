module ApplicationHelper
  NavItem = Data.define(:label, :path, :pattern, :icon)
  NavSection = Data.define(:title, :items)
  SettingsItem = Data.define(:key, :label, :path, :icon, :description)

  def app_nav_sections
    [
      NavSection.new(
        "Overview",
        [
          NavItem.new("Dashboard", dashboard_path, /\A\/(dashboard)?\z/, :dashboard)
        ]
      ),
      NavSection.new(
        "Governance",
        [
          NavItem.new("Capture", capture_sessions_path, /\A\/capture/, :mic),
          NavItem.new("Decisions", decisions_path, /\A\/decisions/, :scale),
          NavItem.new("Actions", action_items_path, /\A\/action_items/, :clipboard),
          NavItem.new("Meetings", meetings_path, /\A\/meetings/, :calendar),
          NavItem.new("Info requests", information_requests_path, /\A\/information_requests/, :mail),
          (NavItem.new("Compliance", compliance_findings_path, /\A\/(compliance|constitution_documents|disputes|interests|filings|officer_appointments)/, :document_search) if can_view_compliance?)
        ].compact
      ),
      NavSection.new(
        "Communications",
        [
          NavItem.new("Updates", updates_path, /\A\/updates/, :megaphone)
        ]
      ),
      NavSection.new(
        "Operations",
        [
          NavItem.new("Roster", operational_events_path, /\A\/operational_events/, :calendar_check)
        ]
      ),
      NavSection.new(
        "Records",
        [
          NavItem.new("Documents", documents_path, /\A\/documents/, :folder_open)
        ]
      ),
      NavSection.new(
        "Directory",
        [
          NavItem.new("Members", members_path, /\A\/members/, :users)
        ]
      ),
      NavSection.new(
        "Administration",
        [
          (NavItem.new("Settings", settings_root_path, /\A\/settings/, :settings) if can_view_settings?)
        ].compact
      )
    ].reject { |section| section.items.empty? }
  end

  def settings_nav_items
    [
      SettingsItem.new(:overview, "Overview", settings_root_path, :dashboard, "Quick links, setup health, and live operational status."),
      SettingsItem.new(:general, "General", settings_general_path, :building, "Organisation profile and core details."),
      SettingsItem.new(:statutory, "Statutory", settings_statutory_path, :archive, "Registered office and contact person history."),
      SettingsItem.new(:membership, "Membership", settings_membership_classes_path, :layers, "Classes, rights, and default member setup."),
      SettingsItem.new(:roles, "Roles", settings_role_definitions_path, :shield, "Local role titles, canonical meanings, and officer roles."),
      SettingsItem.new(:operational_roles, "Roster roles", settings_operational_role_definitions_path, :calendar_check, "Operational roles used on rostered events."),
      SettingsItem.new(:groups, "Groups", settings_groups_path, :folders, "Working groups and operational teams."),
      SettingsItem.new(:communications, "Communications", settings_communications_path, :megaphone, "Sender defaults, templates, and update warning rules."),
      SettingsItem.new(:email, "Email", settings_email_path, :mail, "Mail readiness, sender identity, and test delivery."),
      SettingsItem.new(:branding, "Branding", settings_branding_path, :palette, "Display labels and publication naming."),
      SettingsItem.new(:documents, "Documents", settings_documents_path, :folder_open, "Types, categories, and default visibility."),
      SettingsItem.new(:integrations, "Integrations", settings_integrations_path, :plug, "Connected services and sync readiness."),
      SettingsItem.new(:ai, "AI", settings_ai_path, :sparkles, "Assistive feature switches and review guardrails."),
      SettingsItem.new(:compliance, "Compliance", settings_compliance_path, :scale, "Review cycles and requirement defaults."),
      SettingsItem.new(:errors, "Errors", settings_system_errors_path, :alert, "Persisted application errors and triage status."),
      SettingsItem.new(:jobs, "Jobs", settings_jobs_path, :briefcase, "Background job activity from Solid Queue.")
    ]
  end

  def nav_link_to(item)
    active = request.path.match?(item.pattern)
    classes = [
      "group flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium transition",
      active ? "bg-blue-50 text-blue-700" : "text-slate-600 hover:bg-slate-100 hover:text-slate-900"
    ]

    link_to item.path, class: classes.join(" ") do
      concat ui_icon(item.icon, classes: "size-4 #{active ? 'text-blue-600' : 'text-slate-400 group-hover:text-slate-600'}")
      concat content_tag(:span, item.label)
    end
  end

  def ui_icon(name, classes: "size-4")
    icons = {
      dashboard: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="4" rx="1.5"/><rect x="14" y="10" width="7" height="11" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/></svg>',
      users: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>',
      scale: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="m16 16 3-8 3 8c-1.2 1.8-2.6 2.7-4.5 2.7S17.2 17.8 16 16Z"/><path d="m2 16 3-8 3 8c-1.2 1.8-2.6 2.7-4.5 2.7S3.2 17.8 2 16Z"/><path d="M12 3v18"/><path d="M3 7h18"/><path d="M12 21h4"/></svg>',
      clipboard: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="8" y="2" width="8" height="4" rx="1.5"/><path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2"/><path d="M9 12h6"/><path d="M9 16h6"/></svg>',
      calendar: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M8 2v4"/><path d="M16 2v4"/><rect x="3" y="4" width="18" height="18" rx="2"/><path d="M3 10h18"/></svg>',
      calendar_check: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M8 2v4"/><path d="M16 2v4"/><rect x="3" y="4" width="18" height="18" rx="2"/><path d="M3 10h18"/><path d="m9.5 16 2 2 4-5"/></svg>',
      layers: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="m12 3 9 4.5-9 4.5-9-4.5L12 3Z"/><path d="m3 12 9 4.5 9-4.5"/><path d="m3 16.5 9 4.5 9-4.5"/></svg>',
      folders: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8.5A2.5 2.5 0 0 1 18.5 20h-13A2.5 2.5 0 0 1 3 17.5V7Z"/></svg>',
      folder_open: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v1"/><path d="M3 10h18l-2 8.5A2 2 0 0 1 17 20H6.5a2 2 0 0 1-1.95-1.56L3 10Z"/></svg>',
      badge: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l2.5 2.5L18 6l-1 3 1 3-3.5.5L12 15l-2.5-2.5L6 12l1-3-1-3 3.5-.5L12 3Z"/><path d="M12 15v6"/><path d="m9 18 3 3 3-3"/></svg>',
      shield: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3 5 6v5c0 5 3.4 8.7 7 10 3.6-1.3 7-5 7-10V6l-7-3Z"/><path d="m9.5 12 1.7 1.7 3.3-3.7"/></svg>',
      alert: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 9v4"/><path d="M12 17h.01"/><path d="m10.29 3.86-7.5 13A2 2 0 0 0 4.5 20h15a2 2 0 0 0 1.71-3.14l-7.5-13a2 2 0 0 0-3.42 0Z"/></svg>',
      check: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6 9 17l-5-5"/></svg>',
      clock: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 3"/></svg>',
      user_check: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="m16 11 2 2 4-4"/></svg>',
      megaphone: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="m3 11 11-5v12L3 13v-2Z"/><path d="M14 8a4 4 0 0 1 0 8"/><path d="M6 13v5a2 2 0 0 0 2 2h1"/></svg>',
      document: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H7a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V9l-5-7Z"/><path d="M14 2v7h5"/><path d="M9 13h6"/><path d="M9 17h6"/></svg>',
      document_search: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H7a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h7"/><path d="M14 2v7h5"/><circle cx="17" cy="17" r="3"/><path d="m19.2 19.2 2.3 2.3"/></svg>',
      chevron_down: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="m6 9 6 6 6-6"/></svg>',
      logout: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/></svg>',
      settings: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M10.3 3.4a1 1 0 0 1 1.4-.3l.6.4a2 2 0 0 0 2.4 0l.6-.4a1 1 0 0 1 1.4.3l.8 1.2a2 2 0 0 0 2 1l1.4-.1a1 1 0 0 1 1.1 1.1l-.1 1.4a2 2 0 0 0 1 2l1.2.8a1 1 0 0 1 .3 1.4l-.4.6a2 2 0 0 0 0 2.4l.4.6a1 1 0 0 1-.3 1.4l-1.2.8a2 2 0 0 0-1 2l.1 1.4a1 1 0 0 1-1.1 1.1l-1.4-.1a2 2 0 0 0-2 1l-.8 1.2a1 1 0 0 1-1.4.3l-.6-.4a2 2 0 0 0-2.4 0l-.6.4a1 1 0 0 1-1.4-.3l-.8-1.2a2 2 0 0 0-2-1l-1.4.1a1 1 0 0 1-1.1-1.1l.1-1.4a2 2 0 0 0-1-2l-1.2-.8a1 1 0 0 1-.3-1.4l.4-.6a2 2 0 0 0 0-2.4l-.4-.6a1 1 0 0 1 .3-1.4l1.2-.8a2 2 0 0 0 1-2l-.1-1.4a1 1 0 0 1 1.1-1.1l1.4.1a2 2 0 0 0 2-1l.8-1.2Z"/><circle cx="12" cy="12" r="3"/></svg>',
      building: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M4 21V7a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v14"/><path d="M9 9h1"/><path d="M9 13h1"/><path d="M9 17h1"/><path d="M13 9h1"/><path d="M13 13h1"/><path d="M13 17h1"/><path d="M3 21h18"/></svg>',
      mail: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>',
      palette: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a9 9 0 0 0 0 18h1a3 3 0 0 0 0-6h-1a2 2 0 0 1 0-4h1a4 4 0 0 0 0-8h-1Z"/><circle cx="7.5" cy="10.5" r=".5" fill="currentColor"/><circle cx="12" cy="7.5" r=".5" fill="currentColor"/><circle cx="16.5" cy="10.5" r=".5" fill="currentColor"/></svg>',
      plug: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22v-5"/><path d="M9 8V2"/><path d="M15 8V2"/><path d="M7 8h10v3a5 5 0 0 1-10 0V8Z"/></svg>',
      sparkles: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="m12 3 1.8 4.2L18 9l-4.2 1.8L12 15l-1.8-4.2L6 9l4.2-1.8L12 3Z"/><path d="m19 14 1 2.3L22 17l-2 .7-1 2.3-.9-2.3L16 17l2.1-.7L19 14Z"/><path d="m5 14 .9 2.1L8 17l-2.1.9L5 20l-.9-2.1L2 17l2.1-.9L5 14Z"/></svg>',
      briefcase: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="7" width="18" height="13" rx="2"/><path d="M8 7V5a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/><path d="M3 12h18"/></svg>',
      video: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="6" width="13" height="12" rx="2"/><path d="m16 10 5-3v10l-5-3"/></svg>',
      external_link: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 5h5v5"/><path d="M10 14 19 5"/><path d="M19 14v5H5V5h5"/></svg>',
      copy: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/></svg>',
      archive: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="5" rx="1.5"/><path d="M5 9v9.5A1.5 1.5 0 0 0 6.5 20h11a1.5 1.5 0 0 0 1.5-1.5V9"/><path d="M10 13h4"/></svg>',
      balance: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="m12 2 2.3 5.7L20 10l-5.7 2.3L12 18l-2.3-5.7L4 10l5.7-2.3L12 2Z"/></svg>',
      file_stack: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M8 3h8l4 4v12a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2Z"/><path d="M16 3v4h4"/><path d="M4 7v12a2 2 0 0 0 2 2"/><path d="M10 13h6"/><path d="M10 17h6"/></svg>',
      gavel: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="m14 5 5 5"/><path d="m11 8 5 5"/><path d="m3 21 6-6"/><path d="m8 10 6-6 4 4-6 6"/><path d="M12 16 8 12"/></svg>',
      mic: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2.5" width="6" height="11" rx="3"/><path d="M5 10.5a7 7 0 0 0 14 0"/><path d="M12 17.5v4"/><path d="M8 21.5h8"/></svg>',
      bell: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M6 8a6 6 0 1 1 12 0c0 7 3 7 3 9H3c0-2 3-2 3-9"/><path d="M10 21a2 2 0 0 0 4 0"/></svg>'
    }

    content_tag(:span, icons.fetch(name).html_safe, class: "inline-flex shrink-0 items-center justify-center #{classes}")
  end

  def status_badge(text, tone = :slate)
    tone_classes = {
      slate: "bg-slate-100 text-slate-700 ring-slate-200",
      green: "bg-emerald-50 text-emerald-700 ring-emerald-200",
      amber: "bg-amber-50 text-amber-700 ring-amber-200",
      red: "bg-rose-50 text-rose-700 ring-rose-200",
      blue: "bg-blue-50 text-blue-700 ring-blue-200"
    }

    content_tag :span, text, class: "inline-flex items-center rounded-lg px-2.5 py-1.5 text-xs font-semibold ring-1 ring-inset #{tone_classes.fetch(tone)}"
  end

  def tone_for_status(status)
    case status.to_s
    when "approved", "done", "active", "accepted", "available", "completed", "complete", "resolved", "submitted", "responded", "synced"
      :green
    when "pending", "pending_approval", "in_progress", "scheduled", "assigned", "proposed", "prefer_not", "open", "under_review", "awaiting_response", "due", "upcoming", "syncing", "processing", "circulated"
      :amber
    when "rejected", "archived", "declined", "withdrawn", "cancelled", "unavailable", "overdue", "closed", "needs_attention", "ineligible", "denied", "failed"
      :red
    else
      :slate
    end
  end

  def tone_for_compliance_status(status)
    case status.to_s
    when "aligned"
      :green
    when "partial"
      :amber
    when "unclear"
      :blue
    when "gap"
      :red
    else
      :slate
    end
  end

  def tone_for_requirement_severity(severity)
    case severity.to_s
    when "critical", "high"
      :red
    when "medium"
      :amber
    else
      :blue
    end
  end

  def ai_assistant_label(assistant_name)
    {
      "decision_extractor" => "Decision extraction",
      "action_extractor" => "Action suggestions",
      "update_writer" => "Update drafting",
      "constitution_mapper" => "Constitution mapping",
      "compliance_analyzer" => "Compliance analysis",
      "document_summarizer" => "Document summary",
      "governance_gap_analyzer" => "Governance gap review",
      "meeting_reconstructor" => "Meeting reconstruction"
    }.fetch(assistant_name.to_s, assistant_name.to_s.humanize)
  end

  def meeting_kind_options
    settings_resolver&.meeting_type_options || Meeting::KINDS.map { |meeting_kind| [ meeting_kind.humanize, meeting_kind ] }
  end

  def financial_status_options
    Member::FINANCIAL_STATUSES.map { |status| [ status.humanize, status ] }
  end

  def document_visibility_options
    Document::VISIBILITIES.map { |visibility| [ visibility.humanize, visibility ] }
  end

  def document_link_options
    DocumentLink::LINKABLE_TYPES.map { |type| [ type.underscore.humanize, type ] }
  end

  def document_relationship_options
    DocumentLink::RELATIONSHIP_TYPES.map { |relationship| [ relationship.humanize, relationship ] }
  end

  def tone_for_document_visibility(visibility)
    case visibility
    when "committee_only" then :amber
    when "members" then :green
    when "public" then :blue
    else :slate
    end
  end

  def document_linkable_label(linkable)
    case linkable
    when Meeting, Decision, ActionItem, OperationalEvent, Dispute
      linkable.title
    when RegulatoryFiling
      linkable.filing_type.humanize
    when ComplianceFinding
      linkable.compliance_requirement.title
    when Member
      linkable.name
    when InterestDisclosure
      linkable.title
    when FinancialStatementRecord
      "Financial statements #{l(linkable.period_end, format: :long)}"
    when AnnualReturnRecord
      "Annual return #{l(linkable.period_end, format: :long)}"
    when OfficerAppointment
      "#{linkable.role_definition.name} · #{linkable.member.name}"
    else
      linkable.class.model_name.human
    end
  end

  def document_linkable_path(linkable)
    case linkable
    when Meeting, Decision, ActionItem, OperationalEvent, Member, ComplianceFinding, Dispute, InterestDisclosure, RegulatoryFiling, OfficerAppointment
      polymorphic_path(linkable)
    when FinancialStatementRecord
      regulatory_filing_financial_statement_record_path(linkable.regulatory_filing)
    when AnnualReturnRecord
      regulatory_filing_annual_return_record_path(linkable.regulatory_filing)
    else
      documents_path
    end
  end

  def filing_type_options
    RegulatoryFiling::FILING_TYPES.map { |filing_type| [ filing_type.humanize, filing_type ] }
  end

  def notification_source_path(notification)
    return notifications_path if notification.source.blank?

    polymorphic_path(notification.source)
  rescue StandardError
    notifications_path
  end

  def dispute_status_options
    Dispute::STATUSES.map { |status| [ status.humanize, status ] }
  end

  def dispute_step_type_options
    DisputeStep::STEP_TYPES.map { |step_type| [ step_type.humanize, step_type ] }
  end

  def dispute_step_status_options
    DisputeStep::STATUSES.map { |status| [ status.humanize, status ] }
  end

  def dispute_party_role_options
    DisputeParty::ROLE_OPTIONS.map { |role| [ role.humanize, role ] }
  end

  def dispute_decision_outcome_options
    DisputeDecision::OUTCOMES.map { |outcome| [ outcome.humanize, outcome ] }
  end

  def interest_type_options
    InterestDisclosure::INTEREST_TYPES.map { |interest_type| [ interest_type.humanize, interest_type ] }
  end

  def interest_related_options(organization)
    [
      organization.meetings.reverse_chronologically.map { |meeting| [ "Meeting · #{meeting.title}", "Meeting:#{meeting.id}" ] },
      organization.decisions.reverse_chronologically.map { |decision| [ "Decision · #{decision.title}", "Decision:#{decision.id}" ] },
      organization.action_items.alphabetically.map { |action_item| [ "Action item · #{action_item.title}", "ActionItem:#{action_item.id}" ] }
    ].flatten(1)
  end

  def officer_qualification_options
    OfficerAppointment::QUALIFICATION_STATUSES.map { |status| [ status.humanize, status ] }
  end

  def page_title(title)
    application_name = settings_resolver&.short_label.presence || current_organization&.name.presence || "Governance OS"
    content_for :title, "#{title} | #{application_name}"
  end

  def settings_shell(active_tab:, title:, description:, icon: :settings, actions: nil, &block)
    render "settings/shell",
      active_tab:,
      title:,
      description:,
      icon:,
      actions:,
      content: capture(&block)
  end

  def settings_nav_link_to(item, active_tab)
    active = item.key == active_tab
    classes = [
      "group flex items-start gap-3 rounded-lg px-3 py-3 text-sm transition",
      active ? "bg-slate-100 text-slate-900" : "text-slate-600 hover:bg-slate-50 hover:text-slate-900"
    ]

    link_to item.path, class: classes.join(" ") do
      concat ui_icon(item.icon, classes: "mt-0.5 size-4 #{active ? 'text-slate-700' : 'text-slate-400 group-hover:text-slate-600'}")
      concat content_tag(:span) {
        concat content_tag(:span, item.label, class: "block font-medium")
        concat content_tag(:span, item.description, class: "mt-1 block text-xs leading-5 #{active ? 'text-slate-500' : 'text-slate-400'}")
      }
    end
  end

  def update_delivery_label(update)
    case
    when update.draft? && !email_delivery_configured?
      "Email not configured"
    when update.draft?
      "Draft only"
    when update.delivery_channel != "email"
      "Published without email"
    when update.failed_delivery_count.positive? && update.sent_delivery_count.zero?
      "Delivery failed"
    when update.failed_delivery_count.positive?
      "Delivery issues"
    when update.pending_delivery_count.positive?
      "Sending"
    when update.sent_delivery_count.positive?
      "Email delivered"
    else
      "Email requested"
    end
  end

  def tone_for_update_delivery(update)
    case update_delivery_label(update)
    when "Email delivered"
      :green
    when "Draft only", "Published without email", "Sending"
      :slate
    when "Delivery issues", "Email not configured"
      :amber
    when "Delivery failed"
      :red
    else
      :slate
    end
  end

  def tone_for_system_error(status)
    case status.to_s
    when "resolved"
      :green
    when "acknowledged"
      :blue
    when "ignored"
      :slate
    else
      :amber
    end
  end

  def tone_for_system_severity(severity)
    case severity.to_s
    when "critical", "error"
      :red
    when "warning"
      :amber
    else
      :blue
    end
  end

  def solid_queue_job_status(job, failed_job_ids:, running_job_ids:, scheduled_job_ids:)
    return "failed" if failed_job_ids.include?(job.id)
    return "completed" if job.finished_at.present?
    return "running" if running_job_ids.include?(job.id)
    return "scheduled" if scheduled_job_ids.include?(job.id) || job.scheduled_at.present?

    "queued"
  end

  def tone_for_job_status(status)
    case status.to_s
    when "completed"
      :green
    when "running", "scheduled"
      :blue
    when "failed"
      :red
    else
      :amber
    end
  end

  def form_field_classes
    "mt-2 block w-full rounded-lg border border-slate-200 bg-white px-3.5 py-2.5 text-sm text-slate-900 shadow-sm outline-none transition placeholder:text-slate-400 focus:border-blue-500 focus:ring-4 focus:ring-blue-100"
  end

  def tone_for_provider_status(status)
    case status.to_s
    when "connected"
      :green
    when "disconnected"
      :amber
    else
      :slate
    end
  end

  def meeting_provider_label(provider)
    provider.to_s == "teams" ? "Microsoft Teams" : provider.to_s.humanize
  end

  def meeting_link_launch_label(meeting_link)
    meeting_link.provider == "teams" ? "Open in Teams" : "Open in Zoom"
  end

  def meeting_link_path_for(linkable)
    meeting_meeting_link_path(linkable)
  end

  def meeting_link_provider_button_enabled?(provider)
    settings_resolver.meeting_provider_enabled?(provider)
  end
end
