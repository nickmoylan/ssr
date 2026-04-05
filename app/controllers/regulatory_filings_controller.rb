class RegulatoryFilingsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_regulatory_filing, only: %i[show edit update send_reminder]

  def index
    @regulatory_filings = RegulatoryFiling.filtered(params).where(organization: current_organization)
  end

  def show
    @financial_statement_record = @regulatory_filing.financial_statement_record || @regulatory_filing.build_financial_statement_record(
      organization: current_organization,
      period_start: @regulatory_filing.period_start,
      period_end: @regulatory_filing.period_end
    )
    @annual_return_record = @regulatory_filing.annual_return_record || @regulatory_filing.build_annual_return_record(
      organization: current_organization,
      period_start: @regulatory_filing.period_start,
      period_end: @regulatory_filing.period_end,
      due_on: @regulatory_filing.due_on
    )
  end

  def new
    @regulatory_filing = current_organization.regulatory_filings.new(
      period_start: current_organization.balance_date&.beginning_of_year || Date.current.beginning_of_year,
      period_end: current_organization.balance_date || Date.current.end_of_year
    )
  end

  def create
    @regulatory_filing = current_organization.regulatory_filings.new(regulatory_filing_params)

    if @regulatory_filing.save
      redirect_to @regulatory_filing, notice: "Filing record created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @regulatory_filing.update(regulatory_filing_params)
      redirect_to @regulatory_filing, notice: "Filing record updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def send_reminder
    @regulatory_filing.queue_reminder!(requested_by: current_member)
    redirect_to @regulatory_filing, notice: "Filing reminders queued."
  rescue ActiveRecord::RecordInvalid
    redirect_to @regulatory_filing, alert: @regulatory_filing.errors.full_messages.to_sentence
  end

  private
    def set_regulatory_filing
      @regulatory_filing = current_organization.regulatory_filings.find(params[:id])
    end

    def regulatory_filing_params
      params.expect(regulatory_filing: [ :filing_type, :period_start, :period_end, :due_on, :submitted_on, :status, :reference_number, :notes ])
    end
end
