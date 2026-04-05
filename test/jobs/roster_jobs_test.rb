require "test_helper"

class RosterJobsTest < ActiveJob::TestCase
  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "document conversion job performs the queued conversion" do
    document = organizations(:harbour).documents.create!(
      title: "Job conversion source",
      description: "Source document for the conversion job.",
      document_type: document_types(:policy),
      document_category: document_categories(:general),
      visibility: "committee_only",
      uploaded_by: members(:chair)
    )

    document.add_version!(
      file: Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/sample.pdf"), "application/pdf"),
      uploaded_by: members(:chair),
      notes: "PDF source"
    )

    conversion = document.request_conversion!(target_format: "docx", requested_by: members(:chair))

    assert_difference -> { Document.count } do
      DocumentConversionJob.perform_now(organizations(:harbour).id, conversion.id)
    end

    assert_equal "completed", conversion.reload.status
    assert_equal "docx", conversion.output_document.current_version.file_format
  end

  test "assignment notification job delivers roster assignment emails" do
    assignment = RosterAssignment.create!(
      operational_event: operational_events(:sunday_running_day),
      operational_role_definition: operational_role_definitions(:sign_on_desk),
      member: members(:volunteer),
      status: "assigned",
      note: "Please cover sign-on."
    )

    assert_difference -> { ActionMailer::Base.deliveries.count }, 1 do
      RosterAssignmentNotificationJob.perform_now(
        organizations(:harbour).id,
        operational_events(:sunday_running_day).id,
        members(:chair).id
      )
    end

    assert_equal "assigned", assignment.reload.status
    assert operational_events(:sunday_running_day).reload.assignment_notifications_sent_at.present?
  end

  test "roster reminder job delivers outstanding reminder emails" do
    assignment = RosterAssignment.create!(
      operational_event: operational_events(:sunday_running_day),
      operational_role_definition: operational_role_definitions(:sign_on_desk),
      member: members(:volunteer),
      status: "assigned",
      note: "Please confirm sign-on support."
    )

    assert_difference -> { ActionMailer::Base.deliveries.count }, 2 do
      RosterReminderJob.perform_now(
        organizations(:harbour).id,
        operational_events(:sunday_running_day).id,
        members(:chair).id
      )
    end

    assert_equal "assigned", assignment.reload.status
    assert operational_events(:sunday_running_day).reload.reminder_sent_at.present?
  end
end
