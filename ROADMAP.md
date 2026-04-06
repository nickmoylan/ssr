# Roadmap And Acceptance Contract

This file defines the canonical architecture, phases, and acceptance rules for this system.

All implementation must conform to this.

==================================================
CORE PRODUCT IDENTITY
==================================================

This system is:

- a constitution-aware governance engine
- a compliance execution system
- a member communication system
- an operations coordination system
- a document intelligence system
- an AI-assisted organisational operating system
- a multi-tenant SaaS

It is NOT:
- a generic CRM
- a newsletter tool
- a file manager
- a meeting-only system
- a no-code platform

==================================================
GLOBAL RULES (NON-NEGOTIABLE)
==================================================

1. No fake progress
- no stubs
- no placeholder flows
- no fake integrations
- no fake success states

2. Settings-first
- all configurable values must come from Settings-backed models
- no hardcoded org-specific behavior

3. Workflow-first
- system must support real execution, not just record data
- meetings are supported but not required for all workflows

4. AI assist only
- AI may extract, summarise, analyse, suggest
- AI must NOT:
  - create records automatically
  - send emails
  - approve decisions
  - modify data without confirmation

5. No compatibility layers
- do not preserve broken code
- do not add shims
- fix or replace existing code
- remove dead paths
- keep one canonical implementation per workflow

6. UI standard
- Tailwind 4 + standard Preline
- production-quality UI
- no scaffold UI
- no generic SaaS dashboards
- mobile-first design

7. Rails-native stack
- Rails 8.1.x
- Hotwire
- Solid Queue
- Active Storage
- PostgreSQL

==================================================
PHASES (CANONICAL ORDER)
==================================================

Phase 1 — Core organization and governance foundation
Phase 2 — Communications and updates
Phase 2.5 — Settings and admin operations
Phase 3 — Operations roster
Phase 3.5 — Meeting provider integration (Zoom/Teams)
Phase 4 — Compliance foundation, AI base, Xero base
Phase 5 — Documents, versioning, conversion, linking
Phase 6 — Statutory compliance workflows
Phase 7 — Automation and polish
Phase 7.5 — AI orchestration and gap detection
Phase 7.75 — Governance UX + constitution execution (SSR)
Phase 7.9 — Real-world capture, offline, minutes lifecycle, notifications
Phase 8 — Generic constitution engine + SaaS hardening + cleanup

==================================================
PHASE INTENT (SUMMARY)
==================================================

Phase 1
- members, roles, groups, governance base

Phase 2
- updates, audiences, email

Phase 2.5
- settings, email config, errors, jobs
- refactor earlier phases to use settings

Phase 3
- roster, availability, assignments

Phase 3.5
- Zoom/Teams linking and launch

Phase 4
- constitution ingestion
- compliance structure
- AI base services
- Xero foundation

Phase 5
- documents, versioning, linking
- PDF/DOCX conversion

Phase 6
- disputes
- interests register
- filings
- officer compliance
- registered office/contact person

Phase 7
- reminders
- notifications
- dashboard polish

Phase 7.5
- AI orchestration across system
- gap detection
- suggestions

Phase 7.75
- meeting UX improvements
- agenda
- minutes structure
- AGM execution checks
- quorum/proxy
- membership rules
- information requests
- SSR constitution execution

Phase 7.9
- audio recording
- audio upload
- object storage
- transcription
- offline capture
- sync
- AI reconstruction
- minutes lifecycle (draft/circulated/approved/corrected)
- approval of previous minutes
- correction/versioning
- notifications and quick actions

Phase 8
- generic constitution engine
- rule derivation
- rule confirmation
- system adaptation to rules
- multi-tenancy
- authentication
- onboarding
- deployment readiness
- security
- codebase cleanup

==================================================
ACCEPTANCE STANDARD
==================================================

A phase is only complete if:

- it is reachable via the UI
- workflows complete end-to-end
- data persists correctly
- errors are visible
- empty states are intentional
- no fake behavior exists
- UI is production-quality
- mobile UX still works
- no duplicate implementations exist

==================================================
CLEAN CODEBASE REQUIREMENT
==================================================

At the end of each phase:

- remove unused models
- remove unused services
- remove dead views
- remove unused routes
- remove stale comments
- remove duplicate logic
- remove SSR-specific hardcoding when generalising
- keep one canonical path per workflow

==================================================
MULTI-TENANCY REQUIREMENT
==================================================

- all data must be scoped by organization_id
- no cross-org leakage
- queries must respect current organization

==================================================
CONSTITUTION ENGINE REQUIREMENT
==================================================

- SSR must work fully (Phase 7.75)
- Phase 8 must:
  - derive rules from constitution
  - allow confirmation
  - drive system behavior from rules

Never hardcode constitution logic.

==================================================
MOBILE REQUIREMENT
==================================================

- mobile-first UI
- drawer navigation
- one-column layout
- large tap targets
- no desktop-first regression
- Phase 7.9 capture flows must remain intact

==================================================
REPORTING RULE
==================================================

After each phase:

Report:

1. Fully complete
2. Partial / not complete
3. Refactored / removed code
4. Known gaps

Do not claim completion if:
- any workflow is stubbed
- behavior is fake
- UI is incomplete
- code is duplicated

==================================================
FINAL VALIDATION (END OF PHASE 8)
==================================================

System must support:

- new organization onboarding
- constitution upload
- rule derivation and confirmation
- governance workflows based on rules
- member management
- communication
- roster
- documents
- compliance workflows
- AI assistance
- mobile capture
- multi-org operation
- production deployment

If any of these fail, the system is not complete.
