require "json"
require "net/http"

module Ai
  class Client
    API_URL = URI("https://api.openai.com/v1/responses")

    def initialize(api_key: ENV["OPENAI_API_KEY"], model: ENV.fetch("OPENAI_MODEL", "gpt-4o-mini"))
      @api_key = api_key
      @model = model
    end

    def generate_json(system_prompt:, user_prompt:, schema_name:, schema:)
      raise Ai::UnavailableError, "Add a provider API key in Settings or the environment to enable AI assist." if api_key.blank?

      response = Net::HTTP.start(API_URL.host, API_URL.port, use_ssl: true) do |http|
        request = Net::HTTP::Post.new(API_URL)
        request["Authorization"] = "Bearer #{api_key}"
        request["Content-Type"] = "application/json"
        request.body = {
          model:,
          input: [
            {
              role: "system",
              content: [ { type: "input_text", text: system_prompt } ]
            },
            {
              role: "user",
              content: [ { type: "input_text", text: user_prompt } ]
            }
          ],
          text: {
            format: {
              type: "json_schema",
              name: schema_name,
              strict: true,
              schema:
            }
          }
        }.to_json
        http.request(request)
      end

      parsed = JSON.parse(response.body)
      raise parsed["error"].to_json if response.code.to_i >= 400

      JSON.parse(parsed["output_text"].presence || output_text_from(parsed))
    rescue JSON::ParserError => error
      raise Ai::UnavailableError, "AI returned an unreadable response: #{error.message}"
    rescue StandardError => error
      raise Ai::UnavailableError, error.message
    end

    private
      attr_reader :api_key, :model

      def output_text_from(parsed)
        parsed.fetch("output", []).flat_map { |item| Array(item["content"]) }
          .filter_map { |item| item["text"] if item["text"].present? }
          .join
      end
  end
end
