class MeetingLinksController < ApplicationController
  before_action :set_linkable
  before_action :set_meeting_link, only: %i[update destroy]
  before_action :require_link_management!

  def create
    @meeting_link = @linkable.build_meeting_link(
      meeting_link_params.merge(
        organization: current_organization,
        created_by: current_member
      )
    )

    if @meeting_link.save
      redirect_to @linkable, notice: "#{@meeting_link.provider_label} link saved."
    else
      redirect_to @linkable, alert: @meeting_link.errors.full_messages.to_sentence
    end
  end

  def update
    if @meeting_link.update(meeting_link_params)
      redirect_to @linkable, notice: "#{@meeting_link.provider_label} link updated."
    else
      redirect_to @linkable, alert: @meeting_link.errors.full_messages.to_sentence
    end
  end

  def destroy
    provider_label = @meeting_link.provider_label
    @meeting_link.destroy!
    redirect_to @linkable, notice: "#{provider_label} link removed."
  end

  private
    def set_linkable
      @linkable =
        if params[:meeting_id]
          current_organization.meetings.find(params[:meeting_id])
        elsif params[:operational_event_id]
          current_organization.operational_events.find(params[:operational_event_id])
        end
    end

    def set_meeting_link
      @meeting_link = @linkable.meeting_link
    end

    def require_link_management!
      require_governance_management!
    end

    def meeting_link_params
      params.expect(
        meeting_link: [
          :provider,
          :external_meeting_id,
          :title,
          :join_url,
          :host_url,
          :starts_at,
          :ends_at,
          :status
        ]
      )
    end
end
