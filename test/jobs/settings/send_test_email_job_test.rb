require "test_helper"

class Settings::SendTestEmailJobTest < ActiveJob::TestCase
  test "marks the email test as sent when delivery succeeds" do
    organization = organizations(:harbour)
    member = members(:chair)

    assert_difference -> { ActionMailer::Base.deliveries.count } do
      Settings::SendTestEmailJob.perform_now(organization.id, member.email, member.id)
    end

    email_setting = organization.reload.email_setting
    assert_equal "sent", email_setting.last_test_status
    assert_equal "Delivered successfully.", email_setting.last_test_message
    assert_equal member.email, email_setting.last_test_recipient_email
    assert_not_nil email_setting.last_test_completed_at
  end

  test "marks the email test as failed and records a system error when delivery raises" do
    organization = organizations(:harbour)
    member = members(:chair)

    mailer = SettingsMailer
    singleton = class << mailer; self; end
    singleton.alias_method :__codex_original_with, :with
    singleton.define_method(:with) do |**|
      Object.new.tap do |delivery|
        delivery.define_singleton_method(:test_email) do
          Object.new.tap do |message|
            message.define_singleton_method(:deliver_now) { raise StandardError, "SMTP exploded" }
          end
        end
      end
    end

    assert_raises(StandardError) do
      Settings::SendTestEmailJob.perform_now(organization.id, member.email, member.id)
    end

    email_setting = organization.reload.email_setting
    assert_equal "failed", email_setting.last_test_status
    assert_equal member.email, email_setting.last_test_recipient_email
    assert_includes email_setting.last_test_message, "SMTP exploded"
    assert_equal "settings.email", SystemError.order(:id).last.module_name
  ensure
    singleton.alias_method :with, :__codex_original_with
    singleton.remove_method :__codex_original_with
  end
end
