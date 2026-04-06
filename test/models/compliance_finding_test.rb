require "test_helper"

class ComplianceFindingTest < ActiveSupport::TestCase
  test "meeting record findings use the stored warning threshold" do
    organization = organizations(:harbour)
    organization.compliance_setting.update!(
      governance_review_cycle_months: 1,
      warning_threshold_days: 20
    )
    meetings(:april_committee).update!(
      held_on: Date.current - 15.days,
      status: "held"
    )

    ComplianceFinding.refresh_for!(organization)

    finding = organization.compliance_findings.find_by!(compliance_requirement: compliance_requirements(:governance_review_current))

    assert_equal "partial", finding.status
    assert_includes finding.summary, "need attention soon"
    assert_includes finding.evidence, "next review is due by"
  end

  test "scheduled meetings do not satisfy governance review findings" do
    organization = organizations(:harbour)
    organization.compliance_setting.update!(
      governance_review_cycle_months: 1,
      warning_threshold_days: 5
    )
    meetings(:april_committee).update!(
      held_on: Date.current - 45.days,
      status: "held"
    )
    organization.meetings.create!(
      title: "Scheduled governance placeholder",
      held_on: Date.current + 10.days,
      location: "Online",
      status: "scheduled",
      meeting_kind: "committee"
    )

    ComplianceFinding.refresh_for!(organization)

    finding = organization.compliance_findings.find_by!(compliance_requirement: compliance_requirements(:governance_review_current))

    assert_equal "gap", finding.status
    assert_includes finding.evidence, "Latest meeting held on"
    assert_includes finding.evidence, I18n.l(Date.current - 45.days, format: :long)
  end

  test "compliance evaluation does not depend on hardcoded rule keys" do
    organization = organizations(:harbour)
    requirement = compliance_frameworks(:incorporated_societies).compliance_requirements.create!(
      code: "chair_record_is_current",
      title: "Chair appointment is current",
      description: "An active chair appointment should be recorded.",
      category: "officers",
      severity: "high",
      evidence_type: "governance_role",
      rule_key: nil,
      metadata_json: {
        match_strategy: "active_appointment",
        canonical_kind: "chair"
      }
    )

    ComplianceFinding.refresh_for!(organization)

    finding = organization.compliance_findings.find_by!(compliance_requirement: requirement)

    assert_equal "aligned", finding.status
    assert_includes finding.summary, "currently appointed"
  end

  test "statutory record findings use current registered office and contact records" do
    organization = organizations(:harbour)

    ComplianceFinding.refresh_for!(organization)

    office_finding = organization.compliance_findings.find_by!(compliance_requirement: compliance_requirements(:registered_office_current))
    contact_finding = organization.compliance_findings.find_by!(compliance_requirement: compliance_requirements(:contact_person_current))

    assert_equal "aligned", office_finding.status
    assert_includes office_finding.summary, "current record"
    assert_includes office_finding.evidence, "1 January 2026"
    assert_equal "aligned", contact_finding.status
    assert_includes contact_finding.evidence, "Hana Paku"
  end

  test "statutory filing and officer findings reflect incomplete obligations" do
    organization = organizations(:harbour)

    ComplianceFinding.refresh_for!(organization)

    societies_finding = organization.compliance_findings.find_by!(compliance_requirement: compliance_requirements(:incorporated_societies_return_current))
    consent_finding = organization.compliance_findings.find_by!(compliance_requirement: compliance_requirements(:officer_consent_current))
    qualification_finding = organization.compliance_findings.find_by!(compliance_requirement: compliance_requirements(:officer_qualification_current))

    assert_equal "gap", societies_finding.status
    assert_includes societies_finding.summary, "needs attention"
    assert_equal "gap", consent_finding.status
    assert_includes consent_finding.evidence, officer_appointments(:chair_appointment).role_definition.name
    assert_equal "gap", qualification_finding.status
    assert_includes qualification_finding.evidence, officer_appointments(:treasurer_appointment).role_definition.name
  end
end
