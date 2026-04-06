module Settings
  class BaseController < ApplicationController
    before_action :require_settings_management!

    private
      def settings_record(record_name)
        current_organization.public_send(record_name) || current_organization.public_send("build_#{record_name}")
      end

      def scoped_jobs
        SolidQueue::Job
          .where(
            "(arguments::jsonb -> 'arguments' ->> 0) = :organization_id",
            organization_id: current_organization.id.to_s
          )
          .order(created_at: :desc)
      end

      def safe_date_param(value)
        return if value.blank?

        value.to_date
      rescue Date::Error, ArgumentError
        nil
      end
  end
end
