class MembersController < ApplicationController
  before_action :set_member, only: %i[show edit update destroy]
  before_action :prepare_form_collections, only: %i[new create edit update]
  before_action :require_people_management!, except: %i[index show]

  def index
    @members = current_organization.members
      .includes(:memberships, :role_assignments, :officer_appointments, :groups)
      .alphabetically
  end

  def show
  end

  def new
    @member = current_organization.members.new(status: "active")
  end

  def create
    @member = current_organization.members.new(filtered_member_params)
    save_member(@member, success_notice: "Member added.", failure_view: :new)
  end

  def edit
  end

  def update
    @member.assign_attributes(filtered_member_params)
    save_member(@member, success_notice: "Member updated.", failure_view: :edit)
  end

  def destroy
    @member.update!(status: "archived")
    redirect_to members_path, notice: "Member archived."
  end

  private
    def set_member
      @member = current_organization.members.includes(document_links: { document: [ :document_type, :document_category, current_version: { file_attachment: :blob } ] }).find(params[:id])
    end

    def prepare_form_collections
      @membership_classes = settings_resolver.available_membership_classes
      @groups = settings_resolver.available_groups
      @role_definitions = settings_resolver.assignment_roles
      @officer_role_definitions = settings_resolver.officer_roles
    end

    def member_params
      params.expect(
        member: [
          :first_name,
          :last_name,
          :email,
          :phone,
          :status,
          :financial_status,
          :notes,
          :password,
          :password_confirmation
        ]
      )
    end

    def filtered_member_params
      member_params.tap do |attributes|
        if attributes[:password].blank? && attributes[:password_confirmation].blank?
          attributes.delete(:password)
          attributes.delete(:password_confirmation)
        end
      end
    end

    def sync_member_relationships(member)
      member.assign_membership_class!(params.dig(:member, :membership_class_id))
      member.sync_group_memberships!(params.dig(:member, :group_ids))
      member.sync_role_assignments!(params.dig(:member, :role_definition_ids))
      member.sync_officer_appointments!(params.dig(:member, :officer_role_definition_ids))
    end

    def save_member(member, success_notice:, failure_view:)
      Member.transaction do
        member.save!
        sync_member_relationships(member)
      end

      redirect_to member, notice: success_notice
    rescue ActiveRecord::RecordInvalid => error
      merge_nested_record_errors_into(member, error.record)
      render failure_view, status: :unprocessable_entity
    end

    def merge_nested_record_errors_into(record, failing_record)
      return if failing_record == record

      failing_record.errors.full_messages.each do |message|
        record.errors.add(:base, message)
      end
    end
end
