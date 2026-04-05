module Ai
  class BaseAssistant
    def initialize(organization:, member:)
      @organization = organization
      @member = member
    end

    private
      attr_reader :organization, :member

      def client
        @client ||= Ai::Client.new(
          api_key: organization.settings_resolver.ai_api_key,
          model: organization.settings_resolver.ai_model_name
        )
      end

      def ensure_available!(capability)
        raise Ai::UnavailableError, "AI assist is turned off for this organisation." unless organization.settings_resolver.ai_setting.enabled?
        raise Ai::UnavailableError, "This AI feature is turned off in Settings." unless organization.settings_resolver.ai_enabled_for?(capability)
        raise Ai::UnavailableError, "Add a real provider key in Settings before running AI assist." unless organization.settings_resolver.ai_provider_configured?
      end
  end
end
