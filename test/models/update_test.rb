require "test_helper"

class UpdateTest < ActiveSupport::TestCase
  test "requires an explicit audience" do
    update = organizations(:harbour).updates.new(
      title: "No audience",
      subject: "Missing audience",
      body: "This should not save."
    )

    assert_not update.valid?
    assert_includes update.errors.full_messages, "Select an audience before saving this update."
  end

  test "committee audience resolves governance and officer recipients" do
    update = updates(:draft_committee_update)

    assert_equal [ members(:chair), members(:secretary), members(:volunteer) ].map(&:id).sort,
      update.recipient_members.pluck(:id).sort
  end
end
