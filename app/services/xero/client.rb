require "xero-ruby/version"
require "xero-ruby/configuration"
require "xero-ruby/string_serialization"
require "xero-ruby/api_error"
require "xero-ruby/api_client"

module Xero
  class Client
    def initialize(state: nil)
      @configuration = Configuration.new
      raise ArgumentError, "Xero client credentials are not fully configured." unless @configuration.ready?

      @api_client = XeroRuby::ApiClient.new(credentials: @configuration.credentials(state:))
    end

    def authorization_url
      @api_client.authorization_url
    end

    def token_set_from_callback(params)
      @api_client.get_token_set_from_callback(params.to_h)
    end

    def tenants(token_set:)
      apply_token_set(token_set)

      Array(@api_client.connections).map do |connection|
        attributes =
          if connection.respond_to?(:to_h)
            connection.to_h
          else
            connection
          end

        {
          "id" => attributes[:id] || attributes["id"],
          "tenant_id" => attributes[:tenant_id] || attributes["tenantId"] || attributes["tenant_id"],
          "tenant_name" => attributes[:tenant_name] || attributes["tenantName"] || attributes["tenant_name"]
        }.compact
      end
    end

    def latest_tenant(token_set:)
      tenants(token_set:).last
    end

    def revoke(token_set:)
      @api_client.revoke_token(token_set)
    end

    def refresh(token_set:)
      @api_client.refresh_token_set(token_set)
    end

    private
      def apply_token_set(token_set)
        @api_client.set_token_set(token_set)
      end
  end
end
