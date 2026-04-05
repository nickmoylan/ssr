require "test_helper"

class StatutoryJobsTest < ActiveJob::TestCase
  FakeMailerProxy = Struct.new(:params, :failing_recipients) do
    def method_missing(_name, *_args, &_block)
      self
    end

    def respond_to_missing?(_name, _include_private = false)
      true
    end

    def deliver_now
      raise Net::SMTPFatalError, "Mailbox unavailable" if failing_recipients.include?(params[:recipient_email])

      ActionMailer::Base.deliveries << Mail.new(to: params[:recipient_email], from: "test@example.com", subject: "Statutory reminder")
    end
  end

  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "dispute reminder job sends due-step reminders and timestamps the step" do
    DisputeStepReminderJob.perform_now(
      organizations(:harbour).id,
      disputes(:membership_concern).id,
      members(:chair).id
    )

    assert_equal 6, ActionMailer::Base.deliveries.count
    assert disputes(:membership_concern).reload.last_reminder_sent_at.present?
    assert dispute_steps(:initial_notice).reload.last_reminder_sent_at.present?
  end

  test "filing reminder job sends statutory reminders and timestamps the filing" do
    FilingReminderJob.perform_now(
      organizations(:harbour).id,
      regulatory_filings(:societies_return_2026).id,
      members(:chair).id
    )

    assert_equal 4, ActionMailer::Base.deliveries.count
    assert regulatory_filings(:societies_return_2026).reload.last_reminder_sent_at.present?
  end

  test "officer compliance reminder job sends reminders for incomplete appointments" do
    OfficerComplianceReminderJob.perform_now(
      organizations(:harbour).id,
      members(:chair).id
    )

    assert_equal 8, ActionMailer::Base.deliveries.count
    assert officer_appointments(:chair_appointment).reload.compliance_reminder_sent_at.present?
    assert officer_appointments(:treasurer_appointment).reload.compliance_reminder_sent_at.present?
  end

  test "dispute reminder job fails loudly when every delivery fails" do
    original_count = SystemError.count

    with_broken_statutory_mailer do
      assert_raises(ReminderDeliveryFailure) do
        DisputeStepReminderJob.perform_now(
          organizations(:harbour).id,
          disputes(:membership_concern).id,
          members(:chair).id
        )
      end
    end

    assert_operator SystemError.count, :>, original_count
    assert_nil dispute_steps(:initial_notice).reload.last_reminder_sent_at
  end

  test "filing reminder job fails loudly when every delivery fails" do
    original_count = SystemError.count

    with_broken_statutory_mailer do
      assert_raises(ReminderDeliveryFailure) do
        FilingReminderJob.perform_now(
          organizations(:harbour).id,
          regulatory_filings(:societies_return_2026).id,
          members(:chair).id
        )
      end
    end

    assert_operator SystemError.count, :>, original_count
    assert_nil regulatory_filings(:societies_return_2026).reload.last_reminder_sent_at
  end

  test "officer compliance reminder job fails loudly when every delivery fails" do
    original_count = SystemError.count

    with_broken_statutory_mailer do
      assert_raises(ReminderDeliveryFailure) do
        OfficerComplianceReminderJob.perform_now(
          organizations(:harbour).id,
          members(:chair).id
        )
      end
    end

    assert_operator SystemError.count, :>, original_count
    assert_nil officer_appointments(:chair_appointment).reload.compliance_reminder_sent_at
  end

  test "dispute reminder job raises when any recipient delivery fails" do
    failing_recipient = disputes(:membership_concern).reminder_recipients.first

    with_custom_statutory_mailer(failing_recipients: [ failing_recipient ]) do
      assert_raises(ReminderDeliveryFailure) do
        DisputeStepReminderJob.perform_now(
          organizations(:harbour).id,
          disputes(:membership_concern).id,
          members(:chair).id
        )
      end
    end

    assert dispute_steps(:initial_notice).reload.last_reminder_sent_at.present?
  end

  test "filing reminder job raises when any recipient delivery fails" do
    failing_recipient = organizations(:harbour).statutory_notice_recipients.first

    with_custom_statutory_mailer(failing_recipients: [ failing_recipient ]) do
      assert_raises(ReminderDeliveryFailure) do
        FilingReminderJob.perform_now(
          organizations(:harbour).id,
          regulatory_filings(:societies_return_2026).id,
          members(:chair).id
        )
      end
    end

    assert regulatory_filings(:societies_return_2026).reload.last_reminder_sent_at.present?
  end

  private
    def with_broken_statutory_mailer
      with_custom_statutory_mailer(failing_recipients: :all) { yield }
    end

    def with_custom_statutory_mailer(failing_recipients:)
      mailer_singleton = StatutoryMailer.singleton_class
      mailer_singleton.alias_method :__original_with_for_test, :with
      mailer_singleton.define_method(:with) do |params|
        recipients = failing_recipients == :all ? [ params[:recipient_email] ] : Array(failing_recipients)
        FakeMailerProxy.new(params, recipients)
      end
      yield
    ensure
      if mailer_singleton.method_defined?(:__original_with_for_test)
        mailer_singleton.alias_method :with, :__original_with_for_test
        mailer_singleton.remove_method :__original_with_for_test
      end
    end
end
