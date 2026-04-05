class XeroConnection < ApplicationRecord
  belongs_to :organization

  validates :tenant_id, :connected_at, presence: true
  validates :tenant_id, uniqueness: { scope: :organization_id }

  scope :active, -> { where(disconnected_at: nil) }
  scope :latest, -> { order(connected_at: :desc, created_at: :desc) }

  def connected?
    disconnected_at.blank? && access_token.present? && refresh_token.present?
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

  def access_token
    token_payload["access_token"]
  end

  def refresh_token
    token_payload["refresh_token"]
  end

  def store_tokens!(access_token:, refresh_token:, expires_at: nil)
    self.token_payload = { access_token:, refresh_token: }
    self.token_expires_at = expires_at
    save!
  end

  private
    def encryptor
      secret = Rails.application.secret_key_base
      key = ActiveSupport::KeyGenerator.new(secret).generate_key("xero-connection-token-payload", ActiveSupport::MessageEncryptor.key_len)
      ActiveSupport::MessageEncryptor.new(key)
    end
end
