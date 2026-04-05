class RemoveRosterMeetingLinks < ActiveRecord::Migration[8.1]
  class MeetingLink < ApplicationRecord
    self.table_name = "meeting_links"
  end

  def up
    MeetingLink.where(linkable_type: "OperationalEvent").delete_all
  end

  def down
  end
end
