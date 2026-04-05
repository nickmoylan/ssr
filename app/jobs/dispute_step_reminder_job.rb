class DisputeStepReminderJob < ApplicationJob
  queue_as :mailers

  def perform(organization_id, dispute_id, _requested_by_id)
    organization = Organization.find(organization_id)
    dispute = organization.disputes.find(dispute_id)

    dispute.send_due_step_reminders_now!
  end
end
