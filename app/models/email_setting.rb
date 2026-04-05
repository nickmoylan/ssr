class EmailSetting < ApplicationRecord
  belongs_to :organization

  LAST_TEST_STATUSES = %w[never_run queued sent failed].freeze

  validates :last_test_status, inclusion: { in: LAST_TEST_STATUSES }
  validates :last_test_recipient_email,
    allow_blank: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
end
