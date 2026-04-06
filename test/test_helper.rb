if ENV["COVERAGE"] == "1"
  require "coverage"

  Coverage.start(lines: true, branches: true)
end

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

if ENV["COVERAGE"] == "1"
  Minitest.after_run do
    require "json"
    require "fileutils"

    result = Coverage.result
    project_root = Rails.root.to_s
    tracked_files = result.select { |path, _| path.start_with?("#{project_root}/app/") }

    line_totals = tracked_files.values.reduce({ covered: 0, total: 0 }) do |totals, data|
      Array(data[:lines]).each do |hit_count|
        next if hit_count.nil?

        totals[:total] += 1
        totals[:covered] += 1 if hit_count.positive?
      end
      totals
    end

    branch_totals = tracked_files.values.reduce({ covered: 0, total: 0 }) do |totals, data|
      data.fetch(:branches, {}).each_value do |branches|
        Array(branches).each do |_branch_key, hit_count, *_location|
          totals[:total] += 1
          totals[:covered] += 1 if hit_count.to_i.positive?
        end
      end
      totals
    end

    file_rows = tracked_files.map do |path, data|
      line_hits = Array(data[:lines]).compact
      line_total = line_hits.size
      line_covered = line_hits.count { |count| count.to_i.positive? }
      branch_hits = data.fetch(:branches, {}).values.flat_map { |branches| Array(branches).map { |_branch_key, hit_count, *_location| hit_count.to_i } }
      branch_total = branch_hits.size
      branch_covered = branch_hits.count(&:positive?)

      {
        path: path.delete_prefix("#{project_root}/"),
        line_coverage: line_total.zero? ? 100.0 : ((line_covered.to_f / line_total) * 100).round(2),
        branch_coverage: branch_total.zero? ? 100.0 : ((branch_covered.to_f / branch_total) * 100).round(2)
      }
    end.sort_by { |row| [ row[:line_coverage], row[:branch_coverage], row[:path] ] }

    summary = {
      generated_at: Time.current.iso8601,
      line_coverage: line_totals[:total].zero? ? 100.0 : ((line_totals[:covered].to_f / line_totals[:total]) * 100).round(2),
      branch_coverage: branch_totals[:total].zero? ? 100.0 : ((branch_totals[:covered].to_f / branch_totals[:total]) * 100).round(2),
      minimum_line_coverage: 88.0,
      minimum_branch_coverage: 52.0,
      files: file_rows
    }

    FileUtils.mkdir_p(Rails.root.join("coverage"))
    File.write(Rails.root.join("coverage", "summary.json"), JSON.pretty_generate(summary))

    puts "\nCoverage summary"
    puts "  Lines:    #{summary[:line_coverage]}% (minimum #{summary[:minimum_line_coverage]}%)"
    puts "  Branches: #{summary[:branch_coverage]}% (minimum #{summary[:minimum_branch_coverage]}%)"

    next if summary[:line_coverage] >= summary[:minimum_line_coverage] &&
      summary[:branch_coverage] >= summary[:minimum_branch_coverage]

    raise "Coverage thresholds not met"
  end
end

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: ENV["COVERAGE"] == "1" ? 1 : :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

class ActionDispatch::IntegrationTest
  include ActionDispatch::TestProcess::FixtureFile

  def sign_in_as(member_or_user, password: "password123")
    email = member_or_user.respond_to?(:user) && member_or_user.user.present? ? member_or_user.user.email : member_or_user.email
    post session_path, params: { email:, password: password }
    follow_redirect! if response.redirect?
  end
end
