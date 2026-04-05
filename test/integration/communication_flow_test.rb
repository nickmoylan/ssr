require "test_helper"

class CommunicationFlowTest < ActionDispatch::IntegrationTest
  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "chair creates an update draft with a group audience" do
    sign_in_as members(:chair)

    assert_difference -> { Update.count } do
      post updates_path, params: {
        update: {
          communication_template_id: communication_templates(:volunteer_callout).id,
          title: "Beach cleanup callout",
          subject: "Need weekend volunteers",
          body: "Please confirm if you can help at the cleanup this Saturday.",
          audience_kind: "group",
          group_id: groups(:events).id
        }
      }
    end

    update = Update.order(:id).last
    assert_redirected_to update_path(update)
    assert_equal "group", update.audience.kind
    assert_equal groups(:events), update.audience.group
  end

  test "chair publishes a draft and sends email to the committee" do
    sign_in_as members(:chair)

    assert_difference -> { UpdateDelivery.count }, 3 do
      assert_emails 3 do
        patch publish_update_path(updates(:draft_committee_update), send_email: 1)
      end
    end

    assert_redirected_to update_path(updates(:draft_committee_update))
    assert_equal "published", updates(:draft_committee_update).reload.status
    assert_equal "email", updates(:draft_committee_update).delivery_channel
    assert_equal "Harbour Volunteers <updates@harbourvolunteers.org.nz>", ActionMailer::Base.deliveries.last[:from].value
    assert_equal [ "committee@harbourvolunteers.org.nz" ], ActionMailer::Base.deliveries.last.reply_to
    assert_equal %w[chair@harbourvolunteers.org.nz secretary@harbourvolunteers.org.nz volunteer@harbourvolunteers.org.nz].sort,
      updates(:draft_committee_update).update_deliveries.order(:email).pluck(:email)
  end

  test "publish shows an error when email delivery is not configured" do
    sign_in_as members(:chair)

    previous_value = Rails.configuration.x.email_delivery_configured
    Rails.configuration.x.email_delivery_configured = false

    begin
      patch publish_update_path(updates(:draft_committee_update), send_email: 1)
    ensure
      Rails.configuration.x.email_delivery_configured = previous_value
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "Email delivery is not configured for this environment"
    assert_equal "draft", updates(:draft_committee_update).reload.status
    assert_equal 0, updates(:draft_committee_update).update_deliveries.count
  end

  test "publish shows delivery failure when sending raises" do
    sign_in_as members(:chair)

    failing_delivery = Object.new
    failing_delivery.define_singleton_method(:deliver_now) { raise StandardError, "SMTP timeout" }

    failing_mailer = Object.new
    failing_mailer.define_singleton_method(:publication) { failing_delivery }

    update_mailer_singleton = class << UpdateMailer; self; end
    update_mailer_singleton.alias_method :original_with_for_test, :with
    update_mailer_singleton.define_method(:with) { |*args, **kwargs| failing_mailer }

    begin
      patch publish_update_path(updates(:draft_committee_update), send_email: 1)
    ensure
      update_mailer_singleton.alias_method :with, :original_with_for_test
      update_mailer_singleton.remove_method :original_with_for_test
    end

    assert_redirected_to update_path(updates(:draft_committee_update))
    follow_redirect!
    assert_includes response.body, "Delivery failed"
    assert_includes response.body, "SMTP timeout"
    assert_includes response.body, "Update published, but email delivery failed for every recipient"
  end

  test "preview renders the email body" do
    sign_in_as members(:chair)

    get preview_update_path(updates(:draft_committee_update))

    assert_response :success
    assert_includes response.body, "Kia ora Mere"
    assert_includes response.body, updates(:draft_committee_update).body
  end

  test "preview warns when email is not configured" do
    sign_in_as members(:chair)

    previous_value = Rails.configuration.x.email_delivery_configured
    Rails.configuration.x.email_delivery_configured = false

    begin
      get preview_update_path(updates(:draft_committee_update))
    ensure
      Rails.configuration.x.email_delivery_configured = previous_value
    end

    assert_response :success
    assert_includes response.body, "Email delivery is not configured in this environment yet"
  end

  test "volunteer cannot manage updates or templates" do
    sign_in_as members(:volunteer)

    get new_update_path
    assert_redirected_to dashboard_path

    get settings_communications_path
    assert_redirected_to dashboard_path
  end

  test "dashboard shows the latest sent update" do
    sign_in_as members(:chair)

    get dashboard_path

    assert_response :success
    assert_includes response.body, "AGM notice confirmed"
    assert_includes response.body, "Update history"
    assert_includes response.body, "21 days"
  end
end
