require "test_helper"

class RosterMailerTest < ActionMailer::TestCase
  test "availability request uses settings backed sender details" do
    mail = RosterMailer.with(
      organization: organizations(:harbour),
      event: operational_events(:sunday_running_day),
      member: members(:chair)
    ).availability_request

    assert_equal [ "chair@harbourvolunteers.org.nz" ], mail.to
    assert_equal [ "updates@harbourvolunteers.org.nz" ], mail.from
    assert_equal [ "committee@harbourvolunteers.org.nz" ], mail.reply_to
    assert_equal "Sunday running day: availability request", mail.subject
  end

  test "assignment notification includes the assigned member and event details" do
    assignment = roster_assignments(:chair_duty_coordinator)

    mail = RosterMailer.with(
      organization: organizations(:harbour),
      event: operational_events(:sunday_running_day),
      member: members(:chair),
      assignment:
    ).assignment_notification

    assert_equal [ "chair@harbourvolunteers.org.nz" ], mail.to
    assert_equal "Sunday running day: roster assignment", mail.subject
    assert_includes mail.body.encoded, "Duty coordinator"
  end

  test "availability reminder uses the reminder subject" do
    mail = RosterMailer.with(
      organization: organizations(:harbour),
      event: operational_events(:sunday_running_day),
      member: members(:volunteer)
    ).availability_reminder

    assert_equal "Sunday running day: reminder to respond", mail.subject
  end

  test "assignment reminder includes the role and confirmation prompt" do
    assignment = roster_assignments(:chair_duty_coordinator)

    mail = RosterMailer.with(
      organization: organizations(:harbour),
      event: operational_events(:sunday_running_day),
      member: members(:chair),
      assignment:
    ).assignment_reminder

    assert_equal "Sunday running day: reminder to confirm your role", mail.subject
    assert_includes mail.body.encoded, "Duty coordinator"
  end
end
