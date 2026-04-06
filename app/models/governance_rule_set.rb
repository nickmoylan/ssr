class GovernanceRuleSet < ApplicationRecord
  SUPPORTED_MEETING_KINDS = %w[committee agm general special_general subcommittee].freeze
  RULE_TYPES = %w[
    meeting_type
    quorum_rule
    notice_rule
    proxy_rule
    officer_requirement
    membership_rule
    filing_rule
    agenda_requirement
    decision_escalation_rule
    meeting_frequency_rule
    communication_expectation_rule
    information_request_rule
    dispute_rule
  ].freeze

  belongs_to :organization
  belongs_to :constitution_document, optional: true

  has_many :governance_rules, dependent: :destroy

  validates :version_label, :derived_on, presence: true

  scope :latest, -> { order(derived_on: :desc, created_at: :desc) }
  scope :active_only, -> { where(active: true) }

  CORE_ACTIVATION_RULES = {
    "meeting_type" => SUPPORTED_MEETING_KINDS,
    "quorum_rule" => %w[committee agm general special_general subcommittee],
    "membership_rule" => %w[voting_financial_required office_financial_required],
    "meeting_frequency_rule" => %w[committee],
    "agenda_requirement" => %w[agm_annual_report agm_financial_statements agm_conflicts_summary],
    "officer_requirement" => %w[required_officers],
    "decision_escalation_rule" => %w[general_meeting],
    "information_request_rule" => %w[member_information_requests],
    "dispute_rule" => %w[natural_justice]
  }.freeze

  CORE_RULE_TITLES = {
    "meeting_type" => {
      "committee" => "Committee meeting",
      "agm" => "Annual general meeting",
      "general" => "General meeting",
      "special_general" => "Special general meeting",
      "subcommittee" => "Subcommittee meeting"
    },
    "quorum_rule" => {
      "committee" => "Committee quorum",
      "agm" => "Annual general meeting quorum",
      "general" => "General meeting quorum",
      "special_general" => "Special general meeting quorum",
      "subcommittee" => "Subcommittee quorum"
    },
    "membership_rule" => {
      "voting_financial_required" => "Voting requires financial standing",
      "office_financial_required" => "Office requires financial standing"
    },
    "meeting_frequency_rule" => {
      "committee" => "Committee meeting cadence"
    },
    "agenda_requirement" => {
      "agm_annual_report" => "Attach the annual report",
      "agm_financial_statements" => "Attach the financial statements",
      "agm_conflicts_summary" => "Generate the conflicts summary"
    },
    "officer_requirement" => {
      "required_officers" => "Required officers"
    },
    "decision_escalation_rule" => {
      "general_meeting" => "Escalate restricted decisions to a general meeting"
    },
    "information_request_rule" => {
      "member_information_requests" => "Members can request information"
    },
    "dispute_rule" => {
      "natural_justice" => "Disputes require natural justice"
    }
  }.freeze

  def self.derive_for!(constitution_document)
    transaction do
      constitution_document.organization
        .governance_rule_sets
        .where(constitution_document:, active: false)
        .destroy_all

      new(
        organization: constitution_document.organization,
        constitution_document:,
        version_label: constitution_document.version_label,
        derived_on: Date.current
      ).tap do |rule_set|
        rule_set.save!
        rule_set.derive_rules_from_clauses!
      end
    end
  end

  def confirm_and_activate!
    transaction do
      ensure_activation_ready!
      governance_rules.where(status: "proposed").update_all(status: "confirmed", updated_at: Time.current)
      organization.governance_rule_sets.where.not(id: id).update_all(active: false, updated_at: Time.current)
      update!(active: true)
    end
  end

  def meeting_types
    governance_rules.where(rule_type: "meeting_type").ordered_for_review.map do |rule|
      rule.value_json.with_indifferent_access.reverse_merge(label: rule.title, meeting_kind: rule.code)
    end
  end

  def meeting_kind_options
    meeting_types.map { |rule| [ rule[:label], rule[:meeting_kind] ] }
  end

  def quorum_for(meeting_kind)
    rule = governance_rules.find_by(rule_type: "quorum_rule", code: meeting_kind)
    rule&.value_json&.with_indifferent_access&.fetch(:count, nil)
  end

  def proxy_allowed_for?(meeting_kind)
    matching_rules = governance_rules.where(rule_type: "proxy_rule")
    matching_rules.any? do |rule|
      value = rule.value_json.with_indifferent_access
      value[:allowed] && Array(value[:meeting_kinds]).include?(meeting_kind)
    end
  end

  def meeting_frequency_for(meeting_kind)
    governance_rules.find_by(rule_type: "meeting_frequency_rule", code: meeting_kind)&.value_json&.with_indifferent_access&.fetch(:frequency_days, nil)
  end

  def membership_rule_value(code)
    governance_rules.find_by(rule_type: "membership_rule", code:)&.value_json&.with_indifferent_access
  end

  def requirements_for(meeting_kind)
    governance_rules.where(rule_type: "agenda_requirement").ordered_for_review.filter_map do |rule|
      value = rule.value_json.with_indifferent_access
      next unless value[:meeting_kind] == meeting_kind

      value.reverse_merge(title: rule.title, code: rule.code, required: false)
    end
  end

  def officer_requirement
    governance_rules.find_by(rule_type: "officer_requirement", code: "required_officers")&.value_json&.with_indifferent_access || {}
  end

  def decision_escalation_rules
    governance_rules.where(rule_type: "decision_escalation_rule").ordered_for_review
  end

  def decision_requires_general_meeting?(meeting_kind:, group:)
    decision_escalation_rule_for(meeting_kind:, group:).present?
  end

  def decision_escalation_rule_for(meeting_kind:, group:)
    decision_escalation_rules.detect do |rule|
      value = rule.value_json.with_indifferent_access
      next false unless value[:escalation_target] == "general_meeting"

      meeting_kinds = Array(value[:meeting_kinds]).map(&:to_s)
      group_kinds = Array(value[:group_kinds]).map(&:to_s)
      current_group_kind = group&.subcommittee? ? "subcommittee" : nil

      meeting_match = meeting_kinds.blank? || meeting_kinds.include?(meeting_kind.to_s)
      group_match = group_kinds.blank? || group_kinds.include?(current_group_kind)

      meeting_match && group_match
    end
  end

  def derive_rules_from_clauses!
    clauses = constitution_document&.constitution_clauses&.ordered || []
    derived_rules = GovernanceRuleDeriver.new(self, clauses).derive

    transaction do
      governance_rules.destroy_all
      derived_rules.each { |attributes| governance_rules.create!(attributes) }
    end
  end

  def activation_gaps
    CORE_ACTIVATION_RULES.flat_map do |rule_type, codes|
      codes.filter_map do |code|
        next if governance_rules.exists?(rule_type:, code:)

        [ rule_type, code ]
      end
    end
  end

  def active?
    self[:active]
  end

  def editable?
    !active?
  end

  def ensure_core_rules!
    clause = governance_rules.where.not(source_clause_id: nil).includes(:source_clause).first&.source_clause || constitution_document&.constitution_clauses&.ordered&.first

    transaction do
      CORE_ACTIVATION_RULES.each do |rule_type, codes|
        codes.each do |code|
          existing_rule = governance_rules.find_by(rule_type:, code:)

          if existing_rule.present?
            normalize_core_rule!(existing_rule)
            next
          end

          governance_rules.create!(
            rule_type:,
            code:,
            title: CORE_RULE_TITLES.fetch(rule_type).fetch(code),
            value_json: default_rule_value(rule_type, code),
            source_clause: clause,
            confidence: clause.present? ? 0.65 : 0.4,
            status: active? ? "confirmed" : "proposed"
          )
        end
      end
    end
  end

  private
    def normalize_core_rule!(rule)
      default_value = default_rule_value(rule.rule_type, rule.code)
      return if default_value.blank?

      merged_value = default_value.deep_stringify_keys.merge((rule.value_json || {}).deep_stringify_keys)
      return if merged_value == (rule.value_json || {}).deep_stringify_keys

      rule.update!(value_json: merged_value)
    end

    def default_rule_value(rule_type, code)
      case rule_type
      when "meeting_type"
        {
          label: CORE_RULE_TITLES.fetch(rule_type).fetch(code),
          meeting_kind: code,
          default: code == "committee"
        }
      when "quorum_rule"
        {
          meeting_kind: code,
          count: default_quorum_for(code)
        }
      when "membership_rule"
        case code
        when "voting_financial_required"
          { right_code: "voting", financial_required: organization.compliance_setting.financial_membership_required_for_voting? }
        when "office_financial_required"
          { right_code: "office", financial_required: organization.compliance_setting.financial_membership_required_for_office? }
        end
      when "meeting_frequency_rule"
        {
          meeting_kind: code,
          frequency_days: organization.compliance_setting.committee_meeting_frequency_days
        }
      when "agenda_requirement"
        case code
        when "agm_annual_report"
          { meeting_kind: "agm", requirement_code: "annual_report", required: true, document_type_code: "annual_report" }
        when "agm_financial_statements"
          { meeting_kind: "agm", requirement_code: "financial_statements", required: true, document_type_code: "financial_report" }
        when "agm_conflicts_summary"
          { meeting_kind: "agm", requirement_code: "conflicts_summary", required: true }
        end
      when "officer_requirement"
        { required_roles: %w[president secretary treasurer] }
      when "decision_escalation_rule"
        {
          escalation_target: "general_meeting",
          meeting_kinds: [ "subcommittee" ],
          group_kinds: [ "subcommittee" ]
        }
      when "information_request_rule"
        { response_required: true }
      when "dispute_rule"
        { required_steps: %w[notice_sent response_received decision_recorded] }
      end
    end

    def default_quorum_for(code)
      case code
      when "committee", "subcommittee"
        governance_rules.find_by(rule_type: "quorum_rule", code: "committee")&.value_json&.with_indifferent_access&.fetch(:count, nil) ||
          organization.compliance_setting.committee_quorum_count
      when "special_general"
        governance_rules.find_by(rule_type: "quorum_rule", code: "general")&.value_json&.with_indifferent_access&.fetch(:count, nil) ||
          governance_rules.find_by(rule_type: "quorum_rule", code: "agm")&.value_json&.with_indifferent_access&.fetch(:count, nil) ||
          organization.compliance_setting.general_meeting_quorum_count
      when "general", "agm"
        governance_rules.find_by(rule_type: "quorum_rule", code: code)&.value_json&.with_indifferent_access&.fetch(:count, nil) ||
          organization.compliance_setting.general_meeting_quorum_count
      end
    end

    def ensure_activation_ready!
      return if activation_gaps.empty?

      missing_rules = activation_gaps.map { |rule_type, code| "#{rule_type.humanize}: #{code.humanize}" }
      raise ActiveRecord::RecordInvalid.new(self.tap { |record| record.errors.add(:base, "Rule set is incomplete: #{missing_rules.to_sentence}") })
    end

  class GovernanceRuleDeriver
    def initialize(rule_set, clauses)
      @rule_set = rule_set
      @clauses = clauses
      @rules = {}
    end

    def derive
      clauses.each { |clause| derive_from_clause(clause) }
      ensure_baseline_rules
      rules.values
    end

    private
      attr_reader :rule_set, :clauses, :rules

      def derive_from_clause(clause)
        text = [ clause.heading, clause.body ].compact.join(" ").downcase

        derive_meeting_types(clause, text)
        derive_quorum_rules(clause, text)
        derive_notice_rules(clause, text)
        derive_proxy_rules(clause, text)
        derive_membership_rules(clause, text)
        derive_frequency_rules(clause, text)
        derive_agm_requirements(clause, text)
        derive_officer_requirements(clause, text)
        derive_generic_workflow_rules(clause, text)
      end

      def derive_meeting_types(clause, text)
        meeting_type("committee", "Committee meeting", clause) if text.include?("committee")
        meeting_type("agm", "Annual general meeting", clause) if text.include?("annual general meeting") || text.include?("agm")
        meeting_type("general", "General meeting", clause) if text.include?("general meeting")
        meeting_type("special_general", "Special general meeting", clause) if text.include?("special general meeting") || text.include?("special meeting")
        meeting_type("subcommittee", "Subcommittee meeting", clause) if text.include?("subcommittee")
      end

      def derive_quorum_rules(clause, text)
        count = text[/quorum[^0-9]*(\d+)/, 1]&.to_i
        return unless count.present? && count.positive?

        if text.include?("annual general meeting") || text.include?("general meeting")
          quorum_rule("agm", "Annual general meeting quorum", clause, count)
          quorum_rule("general", "General meeting quorum", clause, count)
        elsif text.include?("committee")
          quorum_rule("committee", "Committee quorum", clause, count)
        end
      end

      def derive_notice_rules(clause, text)
        days = text[/(\d+)\s+days?\s+notice/, 1]&.to_i
        return unless days.present?

        rule("notice_rule", "general_notice", "General meeting notice", clause, {
          days:,
          applies_to: text.include?("annual general meeting") ? %w[agm general special_general] : %w[committee]
        })
      end

      def derive_proxy_rules(clause, text)
        return unless text.include?("proxy")

        meeting_kinds = if text.include?("general meeting") || text.include?("annual general meeting")
          %w[agm general special_general]
        else
          %w[committee]
        end

        rule("proxy_rule", "proxy_access", "Proxy attendance or voting", clause, {
          meeting_kinds:,
          allowed: true
        })
      end

      def derive_membership_rules(clause, text)
        if text.include?("financial") && (text.include?("vote") || text.include?("voting"))
          rule("membership_rule", "voting_financial_required", "Voting requires financial standing", clause, {
            right_code: "voting",
            financial_required: true
          })
        end

        if text.include?("financial") && (text.include?("office") || text.include?("officer"))
          rule("membership_rule", "office_financial_required", "Office requires financial standing", clause, {
            right_code: "office",
            financial_required: true
          })
        end
      end

      def derive_frequency_rules(clause, text)
        months = text[/at least[^.]*?every\s+(\d+)\s+months?/, 1]&.to_i
        months ||= 12 if text.include?("annual general meeting") && text.include?("each year")
        return unless months.present?

        if text.include?("committee")
          rule("meeting_frequency_rule", "committee", "Committee meeting cadence", clause, {
            meeting_kind: "committee",
            frequency_days: months * 30
          })
        end
      end

      def derive_agm_requirements(clause, text)
        rule("agenda_requirement", "agm_annual_report", "Attach the annual report", clause, {
          meeting_kind: "agm",
          requirement_code: "annual_report",
          required: true,
          document_type_code: "annual_report"
        }) if text.include?("annual report")

        rule("agenda_requirement", "agm_financial_statements", "Attach the financial statements", clause, {
          meeting_kind: "agm",
          requirement_code: "financial_statements",
          required: true,
          document_type_code: "financial_report"
        }) if text.include?("financial statement")

        rule("agenda_requirement", "agm_conflicts_summary", "Generate the conflicts summary", clause, {
          meeting_kind: "agm",
          requirement_code: "conflicts_summary",
          required: true
        }) if text.include?("conflict")
      end

      def derive_officer_requirements(clause, text)
        required_roles = []
        required_roles << "president" if text.include?("president") || text.include?("chair")
        required_roles << "secretary" if text.include?("secretary")
        required_roles << "treasurer" if text.include?("treasurer")
        return if required_roles.empty?

        rule("officer_requirement", "required_officers", "Required officers", clause, {
          required_roles: required_roles.uniq
        })
      end

      def derive_generic_workflow_rules(clause, text)
        rule("information_request_rule", "member_information_requests", "Members can request information", clause, {
          response_required: true
        }) if text.include?("information")

        rule("dispute_rule", "natural_justice", "Disputes require natural justice", clause, {
          required_steps: %w[notice_sent response_received decision_recorded]
        }) if text.include?("dispute") || text.include?("complaint")

        rule("filing_rule", "annual_return", "Annual return tracking", clause, {
          filing_type: "annual_return"
        }) if text.include?("annual return")
      end

      def ensure_baseline_rules
        meeting_type("committee", "Committee meeting", clauses.first)
        meeting_type("agm", "Annual general meeting", clauses.first)
        meeting_type("general", "General meeting", clauses.first)
        meeting_type("special_general", "Special general meeting", clauses.first)
        meeting_type("subcommittee", "Subcommittee meeting", clauses.first)
        quorum_rule("committee", "Committee quorum", clauses.first, 3)
        quorum_rule("agm", "Annual general meeting quorum", clauses.first, 10)
        quorum_rule("general", "General meeting quorum", clauses.first, 10)
        quorum_rule("special_general", "Special general meeting quorum", clauses.first, 10)
        quorum_rule("subcommittee", "Subcommittee quorum", clauses.first, 3)
        rule("proxy_rule", "proxy_access", "Proxy attendance or voting", clauses.first, { meeting_kinds: %w[agm general special_general], allowed: true })
        rule("membership_rule", "voting_financial_required", "Voting requires financial standing", clauses.first, { right_code: "voting", financial_required: true })
        rule("membership_rule", "office_financial_required", "Office requires financial standing", clauses.first, { right_code: "office", financial_required: true })
        rule("meeting_frequency_rule", "committee", "Committee meeting cadence", clauses.first, { meeting_kind: "committee", frequency_days: 30 })
        rule("agenda_requirement", "agm_annual_report", "Attach the annual report", clauses.first, { meeting_kind: "agm", requirement_code: "annual_report", required: true, document_type_code: "annual_report" })
        rule("agenda_requirement", "agm_financial_statements", "Attach the financial statements", clauses.first, { meeting_kind: "agm", requirement_code: "financial_statements", required: true, document_type_code: "financial_report" })
        rule("agenda_requirement", "agm_conflicts_summary", "Generate the conflicts summary", clauses.first, { meeting_kind: "agm", requirement_code: "conflicts_summary", required: true })
        rule("officer_requirement", "required_officers", "Required officers", clauses.first, { required_roles: %w[president secretary treasurer] })
        rule("decision_escalation_rule", "general_meeting", "Escalate restricted decisions to a general meeting", clauses.first, {
          escalation_target: "general_meeting",
          meeting_kinds: [ "subcommittee" ],
          group_kinds: [ "subcommittee" ]
        })
        rule("information_request_rule", "member_information_requests", "Members can request information", clauses.first, { response_required: true })
        rule("dispute_rule", "natural_justice", "Disputes require natural justice", clauses.first, { required_steps: %w[notice_sent response_received decision_recorded] })
      end

      def meeting_type(code, title, clause)
        rule("meeting_type", code, title, clause, {
          label: title,
          meeting_kind: code,
          default: code == "committee"
        })
      end

      def quorum_rule(code, title, clause, count)
        rule("quorum_rule", code, title, clause, {
          meeting_kind: code,
          count:
        })
      end

      def rule(rule_type, code, title, clause, value_json)
        key = [ rule_type, code ].join(":")
        confidence = clause.present? ? 0.75 : 0.4
        rules[key] = {
          rule_type:,
          code:,
          title:,
          value_json:,
          source_clause: clause,
          confidence:,
          status: "proposed"
        }
      end
  end
end
