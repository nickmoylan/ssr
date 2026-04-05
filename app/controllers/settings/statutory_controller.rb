module Settings
  class StatutoryController < BaseController
    def show
      @current_registered_office = current_organization.current_registered_office_record
      @registered_office_history = current_organization.registered_office_records.reverse_chronologically
      @registered_office_record = current_organization.registered_office_records.new(created_by: current_member, effective_on: Date.current)
      @current_contact_people = current_organization.current_contact_person_records
      @contact_person_history = current_organization.contact_person_records.reverse_chronologically
      @contact_person_record = current_organization.contact_person_records.new(created_by: current_member, effective_on: Date.current)
      @due_filings = settings_resolver.due_regulatory_filings
      @officer_compliance_gaps = current_organization.officer_appointments.compliance_incomplete.includes(:member, :role_definition)
    end
  end
end
