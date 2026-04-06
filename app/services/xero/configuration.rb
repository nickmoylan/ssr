module Xero
  class Configuration
    REQUIRED_KEYS = %w[
      XERO_CLIENT_ID
      XERO_CLIENT_SECRET
      XERO_REDIRECT_URI
    ].freeze
    DEFAULT_SCOPES = %w[
      openid
      profile
      email
      offline_access
      accounting.transactions
      accounting.settings
    ].freeze

    def ready?
      missing_keys.empty?
    end

    def missing_keys
      REQUIRED_KEYS.select { |key| ENV[key].blank? }
    end

    def credentials(state: nil)
      {
        client_id: ENV.fetch("XERO_CLIENT_ID"),
        client_secret: ENV.fetch("XERO_CLIENT_SECRET"),
        redirect_uri: ENV.fetch("XERO_REDIRECT_URI"),
        scopes: scopes.join(" "),
        state:
      }.compact
    end

    def scopes
      ENV.fetch("XERO_SCOPES", DEFAULT_SCOPES.join(" ")).split
    end

    def redirect_uri
      ENV["XERO_REDIRECT_URI"]
    end
  end
end
