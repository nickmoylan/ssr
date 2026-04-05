class ComplianceSetting < ApplicationRecord
  belongs_to :organization

  validates :governance_review_cycle_months, numericality: { greater_than: 0, less_than_or_equal_to: 36 }
  validates :warning_threshold_days, numericality: { greater_than: 0, less_than_or_equal_to: 365 }
  validates :filing_warning_threshold_days, numericality: { greater_than: 0, less_than_or_equal_to: 365 }
  validates :default_reminder_window_days, :dispute_step_warning_days, :officer_compliance_warning_days,
    numericality: { greater_than: 0, less_than_or_equal_to: 90 }
  validates :committee_meeting_frequency_days, numericality: { greater_than: 0, less_than_or_equal_to: 365 }
  validates :committee_quorum_count, :general_meeting_quorum_count, numericality: { greater_than: 0, less_than_or_equal_to: 500 }
end
