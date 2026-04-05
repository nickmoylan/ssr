module Settings
  class OverviewController < BaseController
    def show
      @open_errors_count = scoped_system_errors.where(status: "open").count
      @recent_errors = scoped_system_errors.latest.limit(3)

      @job_counts = {
        queued: queued_jobs.count,
        running: running_jobs.count,
        scheduled: scheduled_jobs.count,
        completed: completed_jobs.count,
        failed: failed_jobs.count
      }
      @recent_jobs = scoped_jobs.limit(5)
      recent_job_ids = @recent_jobs.pluck(:id)
      @failed_job_ids = SolidQueue::FailedExecution.where(job_id: recent_job_ids).pluck(:job_id).to_set
      @running_job_ids = SolidQueue::ClaimedExecution.where(job_id: recent_job_ids).pluck(:job_id).to_set
      @scheduled_job_ids = SolidQueue::ScheduledExecution.where(job_id: recent_job_ids).pluck(:job_id).to_set

      @membership_class_count = current_organization.membership_classes.active.count
      @role_definition_count = current_organization.role_definitions.active.count
      @group_count = current_organization.groups.active.count
      @operational_role_definition_count = current_organization.operational_role_definitions.active.count
      @template_count = current_organization.communication_templates.active.count
      @constitution_document_count = current_organization.constitution_documents.count
      @compliance_gap_count = current_organization.compliance_findings.where(status: "gap").count
      @open_dispute_count = settings_resolver.open_dispute_count
      @active_interest_disclosure_count = settings_resolver.active_interest_disclosure_count
      @due_filing_count = settings_resolver.due_regulatory_filings.count
      @officer_compliance_gap_count = settings_resolver.officer_compliance_gap_count
      @missing_registered_office = settings_resolver.missing_registered_office?
      @missing_contact_people = settings_resolver.missing_contact_people?
      @last_sent_update = current_organization.last_sent_update
      @missing_roles = current_organization.missing_governance_roles
      @roster_events_at_risk_count = current_organization.operational_events.upcoming.select(&:roster_risk?).count
      @email_setting = settings_record(:email_setting)
      @integration_setting = settings_record(:integration_setting)
      @xero_status = settings_resolver.provider_status("xero")
      @zoom_status = settings_resolver.provider_status("zoom")
      @teams_status = settings_resolver.provider_status("teams")
      @stale_updates = current_organization.update_stale?
    end

    private
      def scoped_system_errors
        SystemError.where(organization_id: current_organization.id).or(SystemError.where(organization_id: nil))
      end

      def queued_jobs
        scoped_jobs.where(finished_at: nil)
          .where.not(id: SolidQueue::ClaimedExecution.select(:job_id))
          .where.not(id: SolidQueue::ScheduledExecution.select(:job_id))
          .where.not(id: SolidQueue::FailedExecution.select(:job_id))
      end

      def running_jobs
        scoped_jobs.where(id: SolidQueue::ClaimedExecution.select(:job_id)).where(finished_at: nil)
      end

      def scheduled_jobs
        scoped_jobs.where(id: SolidQueue::ScheduledExecution.select(:job_id)).where(finished_at: nil)
      end

      def completed_jobs
        scoped_jobs.where.not(finished_at: nil).where.not(id: SolidQueue::FailedExecution.select(:job_id))
      end

      def failed_jobs
        scoped_jobs.where(id: SolidQueue::FailedExecution.select(:job_id))
      end
  end
end
