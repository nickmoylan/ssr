module Settings
  class ContactPersonRecordsController < BaseController
    before_action :set_contact_person_record, only: %i[edit update]

    def create
      @contact_person_record = current_organization.contact_person_records.new(contact_person_record_params.merge(created_by: current_member))

      if @contact_person_record.save
        redirect_to settings_statutory_path, notice: "Contact person recorded."
      else
        redirect_to settings_statutory_path, alert: @contact_person_record.errors.full_messages.to_sentence
      end
    end

    def edit
    end

    def update
      if @contact_person_record.update(contact_person_record_params)
        redirect_to settings_statutory_path, notice: "Contact person record updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private
      def set_contact_person_record
        @contact_person_record = current_organization.contact_person_records.find(params[:id])
      end

      def contact_person_record_params
        params.expect(contact_person_record: [ :member_id, :full_name, :email, :phone, :address, :effective_on, :ended_on ])
      end
  end
end
