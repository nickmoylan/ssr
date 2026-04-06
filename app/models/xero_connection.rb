class XeroConnection < ApplicationRecord
  belongs_to :organization

  validates :tenant_id, :connected_at, presence: true
  validates :tenant_id, uniqueness: { scope: :organization_id }

  scope :active, -> { where(disconnected_at: nil) }
  scope :latest, -> { order(connected_at: :desc, created_at: :desc) }

  def connected?
    disconnected_at.blank? && usable_token_set?
  end

  def token_payload
    return {} if token_payload_ciphertext.blank?

    JSON.parse(encryptor.decrypt_and_verify(token_payload_ciphertext))
  rescue ActiveSupport::MessageEncryptor::InvalidMessage, JSON::ParserError
    {}
  end

  def token_payload=(payload)
    self.token_payload_ciphertext =
      if payload.present?
        encryptor.encrypt_and_sign(payload.deep_stringify_keys.to_json)
      end
  end

  def token_set
    token_payload
  end

  def access_token
    token_payload["access_token"]
  end

  def refresh_token
    token_payload["refresh_token"]
  end

  def token_expired?
    token_expires_at.present? && token_expires_at <= Time.current
  end

  def usable_token_set?
    tenant_id.present? && access_token.present? && refresh_token.present?
  end

  def scope_list
    scopes.presence || token_payload.fetch("scope", "").to_s.split
  end

  def connect!(token_set:, tenant_name:, connected_at: Time.current)
    update!(
      tenant_name: tenant_name,
      connected_at: connected_at,
      disconnected_at: nil,
      webhook_verified_at: nil,
      token_payload: token_set,
      token_expires_at: expires_at_from(token_set),
      scopes: token_set.fetch("scope", "").to_s.split
    )
  end

  def store_tokens!(access_token:, refresh_token:, expires_at: nil)
    connect!(
      token_set: { access_token:, refresh_token:, expires_at: expires_at&.to_i },
      tenant_name: tenant_name,
      connected_at:
    )
  end

  def disconnect!
    update!(
      disconnected_at: Time.current,
      token_payload: {},
      token_expires_at: nil,
      scopes: []
    )
  end

  private
    def expires_at_from(token_set)
      return if token_set.blank?
      return Time.at(token_set["expires_at"]).utc if token_set["expires_at"].present?
      return token_set["expires_at"].to_time if token_set["expires_at"].respond_to?(:to_time)
      return if token_set["expires_in"].blank?

      Time.current + token_set["expires_in"].to_i.seconds
    end

    def encryptor
      secret = Rails.application.secret_key_base
      key = ActiveSupport::KeyGenerator.new(secret).generate_key("xero-connection-token-payload", ActiveSupport::MessageEncryptor.key_len)
      ActiveSupport::MessageEncryptor.new(key)
    end
end
