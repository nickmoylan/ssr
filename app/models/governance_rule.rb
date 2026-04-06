class GovernanceRule < ApplicationRecord
  STATUSES = %w[proposed confirmed overridden].freeze

  belongs_to :governance_rule_set
  belongs_to :source_clause, class_name: "ConstitutionClause", optional: true

  validates :rule_type, :code, :title, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :code, uniqueness: { scope: [ :governance_rule_set_id, :rule_type ] }

  scope :ordered_for_review, -> { order(:rule_type, :title, :code) }

  def pretty_value_json
    JSON.pretty_generate(value_json || {})
  end
end
