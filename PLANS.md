# Product Execution Plan

## Product Direction

Build the operating system for NZ volunteer organisations in complete, production-grade vertical slices. Phase 1 established the member register and governance workflows. Phase 2 added communications with explicit audiences, editable templates, real email delivery, delivery records, and dashboard visibility. Phase 2.5 introduced a first-class Settings and System Setup area and revised earlier phases to use settings-backed configuration. Phase 3 added roster workflows and real notification jobs. Phase 3.5 added manual Zoom and Microsoft Teams meeting-link support for governance meetings. Phase 4 added compliance, bounded AI assist, and honest Xero foundation work. Phase 5 added centralised documents, versioning, linking, conversion, and document AI assist. Phase 6 added the statutory workflow layer for disputes, interests, office/contact history, regulatory filings, and officer compliance. Phase 7.75 makes the constitution executable in day-to-day governance by improving meeting UX, agenda flow, decision traceability, subcommittee support, quorum and proxy tracking, information requests, and settings-backed governance execution checks. Phase 7.9 adds real-world governance capture, offline sync, audio and transcription workflow, review-first AI reconstruction, minutes lifecycle, notification delivery, and quick mobile governance actions. Phase 8 generalises the constitution engine, hardens multi-tenant SaaS isolation, introduces real user and organisation membership auth, adds onboarding, and removes SSR-specific governance assumptions from core execution paths.

## Constraints

- Rails 8.1.x
- PostgreSQL
- Hotwire
- Tailwind CSS 4.x
- standard Preline patterns
- Solid Queue
- Minitest
- No scaffold UI
- No fake dashboards, vanity metrics, or placeholder admin pages
- No implicit broadcasts or simulated email sending
- No shell-only settings tabs

## Frontend Reference Requirements

Reference URL: `https://preline.co/pro/dashboard/index.html`

Treat the reference as the implementation target for shell and page composition, with product content adapted to this domain.

### Extracted UI Rules

- App shell structure:
  - full-height light admin canvas
  - fixed-feeling left sidebar
  - slim white top header
  - main content area on a light gray background
- Sidebar layout:
  - white surface with a border divider
  - compact logo/product block at the top
  - dense stacked navigation links
  - no decorative extras in the footer area
- Header layout:
  - white top bar with subtle bottom border
  - right-aligned utility/action area
  - compact profile dropdown anchored at top-right
- Page header pattern:
  - breadcrumb-like context row
  - concise title
  - short supporting description
  - actions aligned to the right
- Table/list pattern:
  - bordered white card shell
  - compact meta/toolbar row above the table
  - light gray table head
  - dense rows with subtle hover state
- Detail page pattern:
  - composed from bordered white sections
  - top summary/action bar first
  - supporting records in stacked panels or dense tables
- Form pattern:
  - white bordered form sections
  - compact controls
  - labels above inputs
  - action row aligned to the bottom right
- Card/section pattern:
  - small radius only
  - thin borders
  - light shadows
  - white fills on gray canvas
- Spacing rhythm:
  - compact to medium density
  - 4-6 spacing units between section blocks
  - restrained side gutters
- Typography scale:
  - restrained admin typography
  - small uppercase helper labels
  - compact table/body copy
  - one clear page title, not marketing copy
- Button treatments:
  - blue primary buttons
  - bordered white secondary buttons
  - compact height and medium radius
- Badge/status treatments:
  - small pill badges
  - pale backgrounds with colored text
  - status shown as supporting metadata
- Modal/dropdown usage:
  - compact admin utility treatment
  - menus anchored to the triggering control

### Reusable Page Patterns To Match

1. Shell: sidebar + topbar + light content canvas
2. Overview page: breadcrumb + title + summary cards + bordered content cards
3. Register page: page header + toolbar/meta row + dense table card
4. Detail page: summary block + stacked bordered sections
5. Form page: page header + grouped white bordered sections + bottom-right actions
6. Settings page: left inner settings nav + right content panel + grouped forms and dense admin tables

### Subpage Reference Requirements

Additional reference pages inspected:

- `https://preline.co/pro/dashboard/welcome-page.html`
- `https://preline.co/pro/dashboard/account-preferences.html`
- `https://preline.co/pro/dashboard/account-profile.html`
- `https://preline.co/pro/dashboard/account-members.html`
- `https://preline.co/pro/dashboard/account-plan-and-billing.html`
- `https://preline.co/pro/dashboard/plans.html`

Extracted subpage rules:

- Welcome / empty subpages:
  - keep the same shell and page chrome
  - empty states live inside standard content cards
  - supporting CTAs stay compact and aligned with the card or page header
- Settings / form subpages:
  - forms are grouped into stacked white bordered sections
  - each section has a small section heading and supporting copy
  - action rows live at the bottom of the form section
  - controls are compact and utility-focused
- Members / management subpages:
  - summary counters sit above the main table as compact cards
  - the main table remains the primary interaction surface
  - search and primary actions stay in the same horizontal utility band
- Plans / billing subpages:
  - section headers are restrained
  - related records are shown as bordered cards or dense tables within the same page rhythm
  - no oversized decorative spacing between content modules

## Delivery Approach

Work in complete vertical slices. Each slice must include:

1. schema and migrations
2. model validations and domain behavior
3. routes and controllers
4. production-grade UI inside the shared app layout
5. authorization
6. seeds where appropriate
7. Minitest coverage for the critical flows

## Milestones

### Milestone 1: App foundation

- Create the Rails app in this repository
- Configure PostgreSQL, Hotwire, Tailwind, and Solid Queue
- Establish the shared application shell
- Create an `Organization` root record and make all core records belong to it
- Seed one development organization and baseline defaults

Status: complete

### Milestone 5.5: Meeting provider linking vertical slice

Models:

- `MeetingLink`

Workflow:

- Link a real Zoom or Microsoft Teams meeting URL to a governance `Meeting`
- Surface clean join and copy actions on the linked record
- Keep provider state inside Settings -> Integrations with honest status labels
- Support a settings-backed default provider and launch-button preferences
- Keep manual meeting-linking fully useful even when provider APIs are not configured

Status: complete

### Milestone 2: Member register vertical slice

Models:

- `Organization`
- `Member`
- `MembershipClass`
- `Membership`
- `Group`
- `GroupMembership`
- `RoleDefinition`
- `RoleAssignment`
- `OfficerAppointment`

Workflow:

- Create, edit, archive, and view members
- Assign a membership class with active membership dates
- Assign groups
- Assign canonical and local roles
- Track officer appointments separately
- Surface missing governance roles on the dashboard

Status: complete

### Milestone 3: Governance vertical slice

Models:

- `Meeting`
- `Decision`
- `DecisionApproval`
- `ActionItem`
- `MinuteEntry`

Workflow:

- Create meetings
- Record decisions directly or against meetings
- Assign approvers to decisions
- Approve or reject decisions with recorded timestamps
- Create action items from decisions or meetings
- Assign owners and due dates
- Track open, done, and overdue actions

Status: complete

### Milestone 4: Communications vertical slice

Models:

- `CommunicationTemplate`
- `Update`
- `UpdateAudience`
- `UpdateDelivery`

Workflow:

- Create an update from scratch or from a template
- Require an explicit audience before publishing
- Support these audience types:
  - `all_members`
  - `committee`
  - `officers`
  - `group`
- Preview the email before publishing
- Publish the update and send real email when requested
- Record one delivery per recipient with delivery state and timestamp
- Surface the latest sent update and warning state on the dashboard

Status: complete

### Milestone 5: Settings and system setup vertical slice

Settings shell:

- Add Settings as a first-class sidebar destination
- Build a polished settings inner-nav experience for:
  - General
  - Membership
  - Roles
  - Groups
  - Communications
  - Email
  - Branding
  - Integrations
  - AI
  - Compliance
  - Errors
  - Jobs

Settings-backed data architecture:

- Keep general organization setup on `Organization` where it belongs
- Add explicit supporting models for:
  - `CommunicationSetting`
  - `EmailSetting`
  - `BrandingSetting`
  - `IntegrationSetting`
  - `AiSetting`
  - `ComplianceSetting`
- Add `Settings::Resolver` to centralize effective configuration reads

Configuration tabs:

- General:
  - edit organization display and legal details
  - persist operational contact details
- Membership:
  - manage `MembershipClass` records with rights flags and defaults
  - make member forms consume them immediately
- Roles:
  - manage `RoleDefinition` records with local titles and canonical meanings
  - make governance and member flows consume them immediately
- Groups:
  - manage `Group` records with codes, kind, and ordering
  - make member assignment flows consume them immediately
- Communications:
  - manage sender defaults, reply-to, warning thresholds, and templates
  - make updates and mailers consume them immediately
- Email:
  - show real configured/not configured state
  - send real test emails when configured
  - reuse the same sender identity and delivery path as real updates
- Branding:
  - edit display label and publication label
  - reflect them in the app immediately
- Integrations:
  - show honest Xero status using real configuration state only
- AI:
  - persist simple org-level AI feature toggles
- Compliance:
  - persist governance review defaults and officer-role resolution settings

Operational tabs:

- Errors:
  - persist `SystemError` records
  - support filters, readable list, detail view, and status transitions
  - use this path for app-generated errors going forward
- Jobs:
  - show real Solid Queue job state with filters and detail views
  - rely on the queue database, not fake counters

Phase 1 revisions required in this milestone:

- member forms must use settings-backed membership classes, groups, and roles
- dashboard role checks must resolve through settings-backed role definitions and canonical meanings
- no hardcoded list values in feature UIs

Phase 2 revisions required in this milestone:

- sender name, sender email, and reply-to must resolve through settings
- communication warning thresholds must resolve through settings
- communication templates must remain editable and immediately effective
- email test flow must use the same sender and delivery path as real update sends

Status: complete

### Milestone 6: Statutory compliance workflows vertical slice

Models:

- `Dispute`
- `DisputeParty`
- `DisputeStep`
- `DisputeDecision`
- `InterestDisclosure`
- `InterestRegisterEntry`
- `RegisteredOfficeRecord`
- `ContactPersonRecord`
- `RegulatoryFiling`
- `FinancialStatementRecord`
- `AnnualReturnRecord`

Workflow:

- Create and track disputes with parties, procedural steps, notices, responses, and recorded outcomes
- Maintain a real interests register with related-matter entries, recusal records, and persistent disclosure history
- Maintain registered office history with current-state visibility and previous addresses preserved
- Maintain contact person history with current and previous contacts clearly visible
- Track regulatory filings, annual returns, and financial statement preparation/review/submission state with due dates and document links
- Extend officer appointments so consent, eligibility, and qualification checks are tracked as first-class compliance data
- Queue real reminder jobs for due dispute steps, due filings, and missing officer compliance records
- Surface statutory work on the dashboard and compliance pages as actionable work, not notes
- Reuse the central Documents system for disputes, disclosures, filings, annual returns, financial statements, and officer records

Settings integration required in this milestone:

- filing warning thresholds and reminder windows must come from `ComplianceSetting`
- enabled compliance packs must continue to determine active statutory findings
- dashboard and compliance surfaces must read the same settings-backed thresholds

UI requirements in this milestone:

- add disputes list and detail views with procedural timeline
- add interests register list and detail views
- add a real settings/compliance area for registered office and contact person history
- add filings list and detail views with due state and linked records
- add officer compliance list/detail surfaces for missing consent and qualification gaps

Status: complete

### Milestone 6.75: Governance experience and constitution execution vertical slice

Models:

- `AgendaItem`
- `AGMChecklist`
- `MeetingAttendance`
- `InformationRequest`

Workflow:

- Build structured agendas directly on the meeting record and link agenda items to decisions, documents, and action items
- Keep meeting minutes structured around discussion, decisions, and actions
- Track attendance, proxies, and quorum against real meeting settings
- Support group-linked governance work so subcommittee meetings, decisions, and actions stay visible without becoming separate silos
- Track AGM-specific execution items and warn when annual report, financial statements, or conflict summaries are missing
- Surface missing committee meeting cadence, missing governance documents, and unfinancial member eligibility gaps using settings-backed rules
- Record member information requests and their outcomes as a first-class governance workflow
- Flag decisions that need escalation to a general meeting and keep the full navigation chain between meetings, decisions, actions, and documents visible
- Add governance filters and summary surfaces that stay actionable instead of metric-heavy
- Use bounded AI assist to suggest governance gap follow-up actions and draft missing-work responses without auto-executing them

Settings integration required in this milestone:

- meeting frequency thresholds must come from `ComplianceSetting`
- quorum and financial eligibility defaults must come from `ComplianceSetting`
- governance warnings and AI assist must read the same settings-backed execution data

UI requirements in this milestone:

- upgrade meeting detail pages into structured governance workspaces with agenda, minutes, attendance, quorum, decisions, and documents in one place
- keep decision and action pages traceable and filterable without forcing everything through a board-only workflow
- add information request list and detail pages inside the real app shell
- keep document packs logical by reusing `DocumentLink` instead of duplicating storage

Status: complete

### Milestone 7: Roster system vertical slice

Models:

- `OperationalRoleDefinition`
- `OperationalEvent`
- `OperationalRequirement`
- `AvailabilityResponse`
- `RosterAssignment`

Workflow:

- Create and edit operational events with real date ranges, status, and optional group scope
- Manage settings-backed operational role definitions inside Settings
- Define required roster roles and headcount per event
- Collect member availability responses:
  - `available`
  - `unavailable`
  - `prefer_not`
- Restrict roster assignment so members must have responded before they can be assigned
- Assign members to required roles and track:
  - `proposed`
  - `assigned`
  - `accepted`
  - `declined`
  - `withdrawn`
- Surface roster gaps for:
  - unfilled roles
  - declined assignments
  - missing confirmations
- Send real background notifications through Solid Queue for:
  - availability requests
  - assignment notifications
  - reminders
- Show upcoming roster work and gaps on the dashboard

Settings integration required in this milestone:

- event role requirements must use `OperationalRoleDefinition`
- relevant member targeting may optionally use settings-backed `Group`
- all roster mail must use settings-backed sender and reply-to values
- jobs must remain visible through the real Jobs tab

Status: complete

### Milestone 7.9: Governance capture, minutes lifecycle, and notifications vertical slice

Models:

- `CaptureSession`
- `MeetingInput`
- `MeetingRecording`
- `MeetingTranscript`
- `MinuteRecord`
- `Notification`

Workflow:

- Capture governance meetings from phone or desktop with minimal-input notes and optional audio
- Preserve offline drafts on-device and sync them back into the product once the connection returns
- Store uploaded or recorded audio through Active Storage instead of leaving it only on the device
- Run real background transcription jobs with visible pending, processing, completed, and failed states
- Use bounded AI reconstruction to draft meeting summary, structured minutes, decisions, and actions without auto-applying anything
- Require explicit review and confirmation before creating or updating meetings, minute records, decisions, or action items
- Keep minutes in a real lifecycle with draft, circulated, approved, and corrected states plus preserved version history
- Approve previous minutes from a later meeting and create a linked governance decision for the approval event
- Create internal notifications for capture milestones, transcript readiness, approvals required, reminders, and action assignment follow-up
- Run real reminder jobs for transcript review, minutes approval, and captured-meeting follow-up work
- Provide quick actions for recording meetings, adding notes, approving minutes, and completing actions without forcing a boardroom-heavy workflow

Integration requirements in this milestone:

- capture and review must integrate with existing `Meeting`, `Decision`, `ActionItem`, `Document`, `AiRun`, `SystemError`, and Solid Queue surfaces
- notification and reminder jobs must remain visible through the real Jobs tab
- failures must surface honestly through the Errors tab and record-level status fields
- governance dashboard and meeting detail pages must surface capture, minutes lifecycle, and next-step work without fake metrics

UI requirements in this milestone:

- add `Capture` as a first-class governance area inside the main application shell
- keep capture flows mobile-first with large tap targets and low-friction note/audio controls
- surface transcript, reconstruction, and minutes lifecycle status clearly on capture and meeting pages
- add a real notification panel plus a full notifications list with read state

Status: in progress

### Milestone 8: Compliance, AI, and Xero foundation vertical slice

Models:

- `ComplianceFramework`
- `ComplianceRequirement`
- `ConstitutionDocument`
- `ConstitutionClause`
- `ClauseMapping`
- `ComplianceFinding`
- `ComplianceAction`
- `AiRun`
- `XeroConnection`
- `FinanceSnapshot`
- `FinanceReference`

Workflow:

- Upload a real constitution document through Active Storage
- Extract real constitution clauses into persisted `ConstitutionClause` records
- Load active requirement packs from settings-backed compliance configuration
- Create and maintain clause-to-requirement mappings with AI-assisted suggestion and manual review
- Generate persisted compliance findings with readable matrix and detail views
- Convert findings into real governance `ActionItem` records
- Offer bounded AI assist for:
  - extracting decisions from notes
  - extracting action suggestions from notes
  - drafting update content
  - suggesting constitution mappings
  - analysing compliance gaps
- Store every AI interaction in `AiRun`
- Keep AI outputs reviewable, editable, and unsaved until a person confirms
- Show honest Xero connection state and store real connection/snapshot/reference records without faking synced finance data

Settings integration required in this milestone:

- compliance thresholds and enabled packs must come from `ComplianceSetting`
- AI enablement must come from `AiSetting`
- Xero status must integrate with Settings -> Integrations and real `XeroConnection` records
- document and publication-facing labels must respect branding/settings-backed values where relevant

UI requirements in this milestone:

- compliance index and detail pages must use a readable matrix-style layout
- constitution upload and clause review must live inside the product shell
- AI appears as inline assist actions, not a chat-first interface
- Xero remains an honest foundation screen, not a fake accounting dashboard

Status: complete

### Milestone 9: Documents, conversion, and linking vertical slice

Models:

- `DocumentSetting`
- `DocumentType`
- `DocumentCategory`
- `Document`
- `DocumentVersion`
- `DocumentLink`
- `DocumentConversion`

Workflow:

- Add a central document register with searchable list, filters, and detail pages
- Upload real files into centralized storage with metadata, visibility, and optional context linkage
- Keep version history by storing each replacement as a new `DocumentVersion`
- Link documents to real records:
  - `Meeting`
  - `Decision`
  - `ActionItem`
  - `ComplianceFinding`
  - `OperationalEvent`
  - `Member`
- Surface linked documents directly on context pages and allow attaching existing or newly uploaded files
- Run real format conversion jobs through Solid Queue for:
  - `DOCX -> PDF`
  - `PDF -> DOCX`
- Keep conversions honest, visible, and non-destructive by creating output documents instead of overwriting sources
- Offer bounded AI assist for document summary and type suggestion with review-before-save behavior

Settings integration required in this milestone:

- document types must come from settings-backed `DocumentType` records
- document categories must come from settings-backed `DocumentCategory` records
- default document visibility must come from `DocumentSetting`
- no hardcoded document classifications in feature flows

UI requirements in this milestone:

- add `Documents` as a first-class area in the main navigation
- add a `Documents` tab inside Settings for type/category/default visibility management
- keep document index and detail pages consistent with the existing Preline-style shell
- avoid folder trees and generic file-manager patterns

Status: complete

### Milestone 10: Hardening

- Expand integration coverage for settings-backed configuration
- Verify errors and jobs tabs against real data sources
- Verify routes, navigation, and end-to-end flows

Status: complete

### Milestone 11: Generic constitution engine, SaaS auth, onboarding, and cleanup

Models:

- `User`
- `OrganizationMembership`
- `GovernanceRuleSet`
- `GovernanceRule`

Workflow:

- authenticate real users independently of the member register
- allow one user to belong to multiple organizations with organization-scoped roles
- derive proposed governance rules from uploaded constitutions and persist them
- require admin review before a derived rule set becomes active
- drive meeting types, quorum, meeting requirements, membership eligibility, and governance warnings from the active rule set
- onboard a new organization quickly with a guided setup flow
- keep organization data isolated across every authenticated request and navigation path
- remove SSR-branded assumptions from core auth, shell, and governance execution paths

UI requirements in this milestone:

- onboarding must live inside the same polished shell language as the rest of the product
- rule review must be understandable and editable, not a raw data dump
- organization switching must be available in the app shell
- no SSR-specific labels should remain outside SSR-owned seeded data

Status: complete

## Domain Decisions

- Keep organization-owned settings explicit with small dedicated models, not a generic key-value framework
- Use the organization settings resolver for effective values so lookups are centralized
- Keep local role titles visible in the UI and canonical kinds internal to logic
- Keep mail honesty strict: no success without real configured delivery and recorded outcomes
- Use real persisted error and job records instead of simulated monitoring screens

## Dependencies Between Slices

1. Foundation must exist before any product workflow
2. Member register must exist before governance approvals and action ownership
3. Governance dashboard depends on decisions, approvals, actions, roles, and members
4. Communications depends on members, groups, roles, and appointments for audience resolution
5. Settings depends on all prior slices so it can revise them to consume real configuration
6. Statutory compliance workflows depend on governance records, settings-backed compliance thresholds, documents, and real queue-backed reminder delivery
7. Roster depends on members, groups, settings-backed communication, and real queue-backed notification delivery
8. Compliance depends on settings-backed thresholds, Active Storage, governance records, statutory compliance records, and reviewable AI assist
9. Errors and jobs depend on real runtime activity, not mock sources

## Completion Check

The current completed scope is done when a user can:

- manage members, roles, groups, decisions, approvals, and actions through the governance workflows
- send explicit-audience updates with real delivery tracking and settings-backed sender identity
- configure organisation, membership, role, group, communications, branding, AI, compliance, integrations, documents, errors, and jobs from Settings
- manage disputes, interests, registered office history, contact people, filings, annual returns, and officer compliance records through real statutory workflows
- run roster events end to end with availability, assignments, confirmations, gaps, and real notification jobs
- attach Zoom or Microsoft Teams links to governance meetings and use honest provider status in Settings -> Integrations
- upload constitutions, review clause mappings, maintain compliance findings, and turn findings into governance actions
- use bounded AI assist with visible review and confirmation before anything is saved
- maintain a central document register with version history, workflow links, real conversions, and document summaries
- onboard a new organization with a reviewed active governance rule set
- switch safely between organizations under one user account without data leakage
- rely on active governance rules instead of SSR-specific governance assumptions for meeting and membership execution
- inspect real persisted errors and real Solid Queue-backed jobs through the admin surfaces
- run the complete product with passing Minitest coverage and broad integration smoke coverage
