class ConstitutionDocument < ApplicationRecord
  class ClauseExtractor
    CLAUSE_PATTERN = /\A(?:clause\s+)?(\d+(?:\.\d+)*[A-Za-z]?)(?:[.)])?\s*[-:–]?\s+(.+)\z/i

    def initialize(pages)
      @pages = pages
    end

    def extract
      clauses = []
      current = nil

      pages.each do |page|
        page[:text].to_s.split("\n").each do |line|
          normalized = line.to_s.squish
          next if normalized.blank?

          if (match = normalized.match(CLAUSE_PATTERN))
            clauses << build_clause(current) if current
            current = {
              clause_number: match[1].to_s.upcase,
              heading: match[2].presence,
              body_lines: [],
              page_number: page[:page_number]
            }
          elsif current
            current[:body_lines] << normalized
          end
        end
      end

      clauses << build_clause(current) if current
      clauses.compact!
      return clauses if clauses.any?

      fallback_sections
    end

    private
      attr_reader :pages

      def build_clause(current)
        return unless current

        body = current[:body_lines].join(" ").squish
        {
          clause_number: current[:clause_number],
          heading: current[:heading],
          body: body.presence || current[:heading].presence || "Clause text not extracted.",
          page_number: current[:page_number]
        }
      end

      def fallback_sections
        paragraphs = pages.flat_map do |page|
          page[:text].to_s.split(/\n{2,}/).map(&:squish).reject(&:blank?).map do |paragraph|
            [ paragraph, page[:page_number] ]
          end
        end

        paragraphs.each_with_index.map do |(paragraph, page_number), index|
          {
            clause_number: "S#{index + 1}",
            heading: paragraph.truncate(80),
            body: paragraph,
            page_number:
          }
        end
      end
  end
end
