class DocumentConversionJob < ApplicationJob
  queue_as :default

  def perform(organization_id, conversion_id)
    organization = Organization.find(organization_id)
    conversion = organization.document_conversions.find(conversion_id)

    conversion.perform!
  end
end
