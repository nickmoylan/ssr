require "json"
require "net/http"

module Ai
  class MeetingTranscriber
    API_URL = URI("https://api.openai.com/v1/audio/transcriptions")

    def initialize(organization:)
      @organization = organization
    end

    def call(recording:)
      raise Ai::UnavailableError, "Add a real provider key in Settings before running transcription." if organization.settings_resolver.ai_api_key.blank?
      raise Ai::UnavailableError, "Attach audio before requesting transcription." unless recording.audio.attached?

      recording.audio.blob.open do |file|
        response = Net::HTTP.start(API_URL.host, API_URL.port, use_ssl: true) do |http|
          request = Net::HTTP::Post.new(API_URL)
          request["Authorization"] = "Bearer #{organization.settings_resolver.ai_api_key}"
          request["Content-Type"] = "multipart/form-data; boundary=#{boundary}"
          request.body = multipart_body(file:, filename: recording.audio.filename.to_s, content_type: recording.audio.content_type.presence || "audio/webm")
          http.request(request)
        end

        parsed = JSON.parse(response.body)
        raise parsed.fetch("error", {}).to_json if response.code.to_i >= 400

        { "text" => parsed.fetch("text"), "provider" => organization.settings_resolver.ai_provider_name }
      end
    rescue JSON::ParserError => error
      raise Ai::UnavailableError, "Transcription returned an unreadable response: #{error.message}"
    end

    private
      attr_reader :organization

      def boundary
        @boundary ||= "----Codex#{SecureRandom.hex(10)}"
      end

      def multipart_body(file:, filename:, content_type:)
        String.new(encoding: Encoding::BINARY).tap do |body|
          body << "--#{boundary}\r\n"
          body << "Content-Disposition: form-data; name=\"model\"\r\n\r\n"
          body << "#{ENV.fetch("OPENAI_TRANSCRIPTION_MODEL", "gpt-4o-mini-transcribe")}\r\n"
          body << "--#{boundary}\r\n"
          body << "Content-Disposition: form-data; name=\"response_format\"\r\n\r\n"
          body << "json\r\n"
          body << "--#{boundary}\r\n"
          body << "Content-Disposition: form-data; name=\"file\"; filename=\"#{filename}\"\r\n"
          body << "Content-Type: #{content_type}\r\n\r\n"
          body << file.read
          body << "\r\n--#{boundary}--\r\n"
        end
      end
  end
end
