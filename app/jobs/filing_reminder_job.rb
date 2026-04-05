class FilingReminderJob < ApplicationJob
  queue_as :mailers

  def perform(organization_id, regulatory_filing_id, _requested_by_id)
    organization = Organization.find(organization_id)
    regulatory_filing = organization.regulatory_filings.find(regulatory_filing_id)

    regulatory_filing.send_reminder_now!
  end
end
