class AvailabilityRequestJob < ApplicationJob
  queue_as :mailers

  def perform(organization_id, operational_event_id, _requested_by_id)
    organization = Organization.find(organization_id)
    event = organization.operational_events.find(operational_event_id)

    event.send_availability_requests_now!
  end
end
