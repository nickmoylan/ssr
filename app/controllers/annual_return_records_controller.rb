class AnnualReturnRecordsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_regulatory_filing

  def show
    @annual_return_record = @regulatory_filing.annual_return_record || @regulatory_filing.build_annual_return_record(
      organization: current_organization,
      period_start: @regulatory_filing.period_start,
      period_end: @regulatory_filing.period_end,
      due_on: @regulatory_filing.due_on
    )
  end

  def create
    @annual_return_record = @regulatory_filing.build_annual_return_record(
      default_attributes.merge(annual_return_record_params)
    )

    persist_record(@annual_return_record, "Annual return record created.")
  end

  def update
    @annual_return_record = @regulatory_filing.annual_return_record || @regulatory_filing.build_annual_return_record(default_attributes)

    persist_record(@annual_return_record, "Annual return record updated.")
  end

  private
    def set_regulatory_filing
      @regulatory_filing = current_organization.regulatory_filings.find(params[:regulatory_filing_id])
    end

    def annual_return_record_params
      params.expect(annual_return_record: [ :period_start, :period_end, :due_on, :submitted_on, :attached_document_id, :status, :notes ])
    end

    def default_attributes
      {
        organization: current_organization,
        period_start: @regulatory_filing.period_start,
        period_end: @regulatory_filing.period_end,
        due_on: @regulatory_filing.due_on
      }
    end

    def persist_record(record, notice)
      if record.update(annual_return_record_params)
        redirect_to regulatory_filing_path(@regulatory_filing), notice:
      else
        redirect_to regulatory_filing_path(@regulatory_filing), alert: record.errors.full_messages.to_sentence
      end
    end
end
