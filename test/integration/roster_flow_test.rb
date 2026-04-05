require "test_helper"

class RosterFlowTest < ActionDispatch::IntegrationTest
  setup do
    ActionMailer::Base.deliveries.clear
    clear_queue_tables
  end

  test "chair can create an event and dashboard shows roster work" do
    sign_in_as members(:chair)

    assert_difference -> { OperationalEvent.count } do
      post operational_events_path, params: {
        operational_event: {
          title: "Autumn open day",
          event_type: "open_day",
          starts_at: 10.days.from_now.change(hour: 9, min: 0).strftime("%Y-%m-%dT%H:%M"),
          ends_at: 10.days.from_now.change(hour: 14, min: 0).strftime("%Y-%m-%dT%H:%M"),
          status: "draft",
          group_id: groups(:events).id,
          notes: "Talk to visitors and keep the day moving."
        }
      }
    end

    get dashboard_path

    assert_response :success
    assert_includes response.body, "Upcoming roster events"
    assert_includes response.body, "Sunday running day"
    assert_includes response.body, "Roster gaps"
  end

  test "settings roster roles flow through to the event requirement form" do
    sign_in_as members(:chair)

    assert_difference -> { OperationalRoleDefinition.count } do
      post settings_operational_role_definitions_path, params: {
        operational_role_definition: {
          name: "Parking lead",
          code: "parking_lead",
          description: "Keeps parking and arrivals under control.",
          active: "1",
          sort_order: "35"
        }
      }
    end

    get operational_event_path(operational_events(:working_bee))

    assert_response :success
    assert_includes response.body, "Parking lead"
  end

  test "member availability and roster confirmations persist through the real workflow" do
    sign_in_as members(:secretary)

    post operational_event_availability_response_path(operational_events(:sunday_running_day)), params: {
      availability_response: {
        status: "prefer_not",
        notes: "Can help if needed after the first hour."
      }
    }

    assert_redirected_to operational_event_path(operational_events(:sunday_running_day))
    assert_equal "prefer_not", AvailabilityResponse.where(
      operational_event: operational_events(:sunday_running_day),
      member: members(:secretary)
    ).pick(:status)

    sign_in_as members(:chair)

    assert_difference -> { RosterAssignment.count } do
      post operational_event_roster_assignments_path(operational_events(:sunday_running_day)), params: {
        roster_assignment: {
          operational_role_definition_id: operational_role_definitions(:sign_on_desk).id,
          member_id: members(:secretary).id,
          status: "assigned",
          note: "Please take the first sign-on shift."
        }
      }
    end

    assignment = RosterAssignment.order(:id).last
    assert_redirected_to operational_event_path(operational_events(:sunday_running_day))

    sign_in_as members(:secretary)
    patch accept_operational_event_roster_assignment_path(operational_events(:sunday_running_day), assignment)

    assert_redirected_to operational_event_path(operational_events(:sunday_running_day))
    assert_equal "accepted", assignment.reload.status
  end

  test "assignment is blocked until the role is required and the member has responded" do
    sign_in_as members(:chair)

    assert_no_difference -> { RosterAssignment.count } do
      post operational_event_roster_assignments_path(operational_events(:working_bee)), params: {
        roster_assignment: {
          operational_role_definition_id: operational_role_definitions(:marshal).id,
          member_id: members(:volunteer).id,
          status: "assigned",
          note: "This should fail."
        }
      }
    end

    assert_redirected_to operational_event_path(operational_events(:working_bee))
    follow_redirect!
    assert_includes response.body, "must be added to the event requirements before it can be assigned"
  end

  test "availability requests queue a real job and delivery uses settings-backed sender details" do
    sign_in_as members(:chair)

    assert_difference -> { SolidQueue::Job.count }, 1 do
      post request_availability_operational_event_path(operational_events(:sunday_running_day))
    end

    job = SolidQueue::Job.order(:id).last
    assert_equal "AvailabilityRequestJob", job.class_name

    assert_emails 1 do
      AvailabilityRequestJob.perform_now(organizations(:harbour).id, operational_events(:sunday_running_day).id, members(:chair).id)
    end

    delivery = ActionMailer::Base.deliveries.last
    assert_equal "Harbour Volunteers <updates@harbourvolunteers.org.nz>", delivery[:from].value
    assert_equal [ "committee@harbourvolunteers.org.nz" ], delivery.reply_to

    get settings_jobs_path
    assert_response :success
    assert_includes response.body, "AvailabilityRequestJob"
  end

  test "assignment notifications and reminders queue real jobs" do
    sign_in_as members(:chair)

    RosterAssignment.create!(
      operational_event: operational_events(:sunday_running_day),
      operational_role_definition: operational_role_definitions(:sign_on_desk),
      member: members(:volunteer),
      status: "assigned",
      note: "Please cover sign-on."
    )

    assert_difference -> { SolidQueue::Job.count }, 2 do
      post send_assignment_notifications_operational_event_path(operational_events(:sunday_running_day))
      post send_reminders_operational_event_path(operational_events(:sunday_running_day))
    end

    job_classes = SolidQueue::Job.order(:id).last(2).map(&:class_name)
    assert_includes job_classes, "RosterAssignmentNotificationJob"
    assert_includes job_classes, "RosterReminderJob"
  end

  private
    def clear_queue_tables
      SolidQueue::BlockedExecution.delete_all
      SolidQueue::ClaimedExecution.delete_all
      SolidQueue::FailedExecution.delete_all
      SolidQueue::ReadyExecution.delete_all
      SolidQueue::RecurringExecution.delete_all
      SolidQueue::ScheduledExecution.delete_all
      SolidQueue::Job.delete_all
    end
end
