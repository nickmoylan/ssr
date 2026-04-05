module Settings
  class JobsController < BaseController
    before_action :set_job, only: :show

    def index
      @jobs = filtered_jobs.limit(100)
      job_ids = @jobs.pluck(:id)
      @failed_job_ids = SolidQueue::FailedExecution.where(job_id: job_ids).pluck(:job_id).to_set
      @running_job_ids = SolidQueue::ClaimedExecution.where(job_id: job_ids).pluck(:job_id).to_set
      @scheduled_job_ids = SolidQueue::ScheduledExecution.where(job_id: job_ids).pluck(:job_id).to_set
      @queue_names = scoped_jobs.reorder(nil).distinct.order(:queue_name).pluck(:queue_name)
      @job_classes = scoped_jobs.reorder(nil).distinct.order(:class_name).pluck(:class_name)
    end

    def show
      @failed_execution = SolidQueue::FailedExecution.find_by(job_id: @job.id)
      @claimed_execution = SolidQueue::ClaimedExecution.find_by(job_id: @job.id)
      @scheduled_execution = SolidQueue::ScheduledExecution.find_by(job_id: @job.id)
      @ready_execution = SolidQueue::ReadyExecution.find_by(job_id: @job.id)
      @job_status = if @failed_execution
        "failed"
      elsif @job.finished_at?
        "completed"
      elsif @claimed_execution
        "running"
      elsif @scheduled_execution || @job.scheduled_at.present?
        "scheduled"
      else
        "queued"
      end
    end

    private
      def set_job
        @job = scoped_jobs.find(params[:id])
      end

      def filtered_jobs
        jobs = scoped_jobs
        jobs = jobs.where(queue_name: params[:queue]) if params[:queue].present?
        jobs = jobs.where(class_name: params[:job_class]) if params[:job_class].present?
        jobs = jobs.where("created_at >= ?", safe_date_param(params[:from]).beginning_of_day) if safe_date_param(params[:from])
        jobs = jobs.where("created_at <= ?", safe_date_param(params[:to]).end_of_day) if safe_date_param(params[:to])
        jobs = jobs.where("class_name ILIKE :term OR active_job_id ILIKE :term OR arguments::text ILIKE :term", term: "%#{params[:query]}%") if params[:query].present?
        apply_status_filter(jobs)
      end

      def apply_status_filter(jobs)
        case params[:status]
        when "failed"
          jobs.where(id: SolidQueue::FailedExecution.select(:job_id))
        when "running"
          jobs.where(id: SolidQueue::ClaimedExecution.select(:job_id)).where(finished_at: nil)
        when "scheduled"
          jobs.where(id: SolidQueue::ScheduledExecution.select(:job_id)).where(finished_at: nil)
        when "completed"
          jobs.where.not(finished_at: nil).where.not(id: SolidQueue::FailedExecution.select(:job_id))
        when "queued"
          jobs.where(finished_at: nil)
            .where.not(id: SolidQueue::ClaimedExecution.select(:job_id))
            .where.not(id: SolidQueue::ScheduledExecution.select(:job_id))
            .where.not(id: SolidQueue::FailedExecution.select(:job_id))
        else
          jobs
        end
      end
  end
end
