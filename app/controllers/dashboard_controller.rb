class DashboardController < ApplicationController
  def show
    @overdue_actions = overdue_actions_scope
      .includes(:owner, :decision)
      .limit(8)
    @pending_approvals = pending_approvals_scope
      .includes(:decision, :approver)
      .order(created_at: :asc)
      .limit(8)
    @missing_roles = current_organization.missing_governance_roles
    @recent_governance_meetings = current_organization.meetings.includes(:group).reverse_chronologically.limit(5)
    @recent_decisions = current_organization.decisions.includes(:meeting, :group).reverse_chronologically.limit(5)
    @recent_action_items = current_organization.action_items.includes(:owner, :group).alphabetically.limit(5)
    @last_sent_update = current_organization.last_sent_update
    @stale_updates = current_organization.update_stale?
    @compliance_gap_count = current_organization.compliance_findings.where(status: "gap").count
    @governance_review_due = settings_resolver.governance_review_due?
    @governance_review_warning = settings_resolver.governance_review_warning?
    @governance_review_due_on = settings_resolver.governance_review_due_on
    @open_disputes = current_organization.disputes.open_cases.latest.limit(5)
    @active_interest_disclosure_count = settings_resolver.active_interest_disclosure_count
    @due_regulatory_filings = settings_resolver.due_regulatory_filings.first(5)
    @missing_registered_office = settings_resolver.missing_registered_office?
    @missing_contact_people = settings_resolver.missing_contact_people?
    @officer_compliance_gap_count = settings_resolver.officer_compliance_gap_count
    @committee_meeting_due_on = settings_resolver.committee_meeting_due_on
    @committee_meeting_warning = settings_resolver.committee_meeting_warning?
    @committee_meeting_overdue = settings_resolver.committee_meeting_overdue?
    @agm_meetings_missing_requirements = settings_resolver.agm_meetings_missing_requirements.first(5)
    @unfinancial_members = settings_resolver.unfinancial_members
    @open_information_requests = information_requests_scope.includes(:member).limit(5)
    @governance_execution_gaps = settings_resolver.governance_execution_gaps.first(6)
    @pending_capture_reviews = current_organization.capture_sessions.includes(:meeting, :meeting_transcripts, :minute_records).latest.select { |capture_session| capture_session.latest_transcript&.completed? && capture_session.minute_records.empty? }.first(5)
    @circulated_minute_records = circulated_minute_records_scope.includes(:meeting).latest.limit(5)
    @unread_notifications = current_member.notifications.unread.latest.limit(5)
    @upcoming_operational_events = current_organization.operational_events
      .includes(:group, operational_requirements: :operational_role_definition, roster_assignments: :operational_role_definition)
      .upcoming
      .limit(5)
    @roster_gaps = @upcoming_operational_events.sum(&:gap_count)
    @roster_missing_responses = @upcoming_operational_events.sum(&:pending_response_count)
    @roster_events_at_risk = @upcoming_operational_events.select(&:roster_risk?)
  end

  private
    def overdue_actions_scope
      scope = current_organization.action_items.overdue
      return scope if can_manage_governance?

      scope.where(owner: current_member)
    end

    def pending_approvals_scope
      scope = current_organization.decision_approvals.where(status: "pending")
      return scope if can_manage_governance?

      scope.where(approver: current_member)
    end

    def circulated_minute_records_scope
      return current_organization.minute_records.pending_approval if can_manage_governance?

      current_organization.minute_records.none
    end

    def information_requests_scope
      scope = current_organization.information_requests.where(status: "submitted")
      return scope if can_manage_governance?

      scope.where(member: current_member)
    end
end
