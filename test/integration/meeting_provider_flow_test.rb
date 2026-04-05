require "test_helper"

class MeetingProviderFlowTest < ActionDispatch::IntegrationTest
  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "chair can attach a zoom meeting link to a governance meeting and it persists" do
    sign_in_as members(:chair)

    meeting = organizations(:harbour).meetings.create!(
      title: "Special governance meeting",
      held_on: Date.new(2026, 4, 18),
      location: "Online",
      status: "scheduled",
      notes: "Used for provider linking coverage."
    )

    assert_difference -> { MeetingLink.count } do
      post meeting_meeting_link_path(meeting), params: {
        meeting_link: {
          provider: "zoom",
          title: "Special governance Zoom room",
          join_url: "https://zoom.us/j/4455667788",
          host_url: "https://zoom.us/s/4455667788?zak=host",
          external_meeting_id: "4455667788",
          starts_at: "2026-04-18T18:30",
          ends_at: "2026-04-18T19:30",
          status: "active"
        }
      }
    end

    assert_redirected_to meeting_path(meeting)
    follow_redirect!

    assert_response :success
    assert_includes response.body, "Special governance Zoom room"
    assert_includes response.body, "Open in Zoom"
    assert_includes response.body, "Join meeting"
    assert_includes response.body, "Copy join link"
    assert_equal "zoom", meeting.reload.meeting_link.provider
    assert_equal "https://zoom.us/j/4455667788", meeting.meeting_link.join_url

    get meeting_path(meeting)
    assert_response :success
    assert_includes response.body, "https://zoom.us/j/4455667788"
  end

  test "meeting provider links stay on governance meetings, not roster events" do
    sign_in_as members(:chair)

    get operational_event_path(operational_events(:working_bee))

    assert_response :success
    refute_includes response.body, "Provider meeting"
    assert_raises(NoMethodError) do
      operational_event_meeting_link_path(operational_events(:working_bee))
    end
  end

  test "integrations settings drive default provider and provider-specific launch buttons honestly" do
    sign_in_as members(:chair)

    get settings_integrations_path

    assert_response :success
    assert_includes response.body, "Zoom"
    assert_includes response.body, "Microsoft Teams"
    assert_includes response.body, "Not configured"

    patch settings_integrations_path, params: {
      integration_setting: {
        default_meeting_provider: "teams",
        zoom_launch_enabled: "1",
        teams_launch_enabled: "0",
        zoom_notes: "Zoom is available for manual links.",
        teams_notes: "Teams links are allowed but provider launch buttons are hidden."
      }
    }

    assert_redirected_to settings_integrations_path

    meeting = organizations(:harbour).meetings.create!(
      title: "Teams-first meeting",
      held_on: Date.new(2026, 4, 24),
      location: "Online",
      status: "scheduled",
      notes: "Used for settings-backed provider defaults."
    )

    get meeting_path(meeting)

    assert_response :success
    assert_select "option[selected='selected'][value='teams']", text: "Microsoft Teams"

    post meeting_meeting_link_path(meeting), params: {
      meeting_link: {
        provider: "teams",
        title: "Teams-first room",
        join_url: "https://teams.microsoft.com/l/meetup-join/19%3Ateamsfirst",
        status: "active"
      }
    }

    follow_redirect!
    assert_response :success
    refute_includes response.body, "Open in Teams"
    assert_includes response.body, "Join meeting"
    assert_includes response.body, "Provider launch button is turned off in Settings"
  end

  test "roster notifications stay focused on roster details without meeting links" do
    sign_in_as members(:chair)

    assert_emails 1 do
      AvailabilityRequestJob.perform_now(
        organizations(:harbour).id,
        operational_events(:sunday_running_day).id,
        members(:chair).id
      )
    end

    delivery = ActionMailer::Base.deliveries.last
    refute_includes delivery.text_part.body.decoded, "Online briefing link:"
  end

  test "invalid meeting link submission shows a visible error and does not persist" do
    sign_in_as members(:chair)

    meeting = organizations(:harbour).meetings.create!(
      title: "Broken link check",
      held_on: Date.new(2026, 4, 29),
      location: "Online",
      status: "scheduled",
      notes: "Used for invalid provider URL coverage."
    )

    assert_no_difference -> { MeetingLink.count } do
      post meeting_meeting_link_path(meeting), params: {
        meeting_link: {
          provider: "zoom",
          title: "Broken link",
          join_url: "not-a-valid-url",
          status: "active"
        }
      }
    end

    assert_redirected_to meeting_path(meeting)
    follow_redirect!
    assert_includes response.body, "Join url must be a full http or https URL"
  end

  test "provider link can be removed from the governance meeting UI flow" do
    sign_in_as members(:chair)

    assert_difference -> { MeetingLink.count }, -1 do
      delete meeting_meeting_link_path(meetings(:april_committee))
    end

    assert_redirected_to meeting_path(meetings(:april_committee))
    follow_redirect!
    assert_includes response.body, "No online meeting linked yet"
  end
end
