class FinancialStatementRecordsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_regulatory_filing

  def show
    @financial_statement_record = @regulatory_filing.financial_statement_record || @regulatory_filing.build_financial_statement_record(
      organization: current_organization,
      period_start: @regulatory_filing.period_start,
      period_end: @regulatory_filing.period_end
    )
  end

  def create
    @financial_statement_record = @regulatory_filing.build_financial_statement_record(
      default_attributes.merge(financial_statement_record_params)
    )

    persist_record(@financial_statement_record, "Financial statement record created.")
  end

  def update
    @financial_statement_record = @regulatory_filing.financial_statement_record || @regulatory_filing.build_financial_statement_record(default_attributes)

    persist_record(@financial_statement_record, "Financial statement record updated.")
  end

  private
    def set_regulatory_filing
      @regulatory_filing = current_organization.regulatory_filings.find(params[:regulatory_filing_id])
    end

    def financial_statement_record_params
      params.expect(financial_statement_record: [ :period_start, :period_end, :prepared_on, :reviewed_on, :attached_document_id, :status, :notes ])
    end

    def default_attributes
      {
        organization: current_organization,
        period_start: @regulatory_filing.period_start,
        period_end: @regulatory_filing.period_end
      }
    end

    def persist_record(record, notice)
      if record.update(financial_statement_record_params)
        redirect_to regulatory_filing_path(@regulatory_filing), notice:
      else
        redirect_to regulatory_filing_path(@regulatory_filing), alert: record.errors.full_messages.to_sentence
      end
    end
end
