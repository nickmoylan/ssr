class CommunicationSetting < ApplicationRecord
  belongs_to :organization

  validates :update_warning_threshold_days, numericality: { greater_than: 0, less_than_or_equal_to: 365 }
  validates :default_sender_email, :default_reply_to_email,
    allow_blank: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
end
