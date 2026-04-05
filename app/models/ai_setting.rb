class AiSetting < ApplicationRecord
  belongs_to :organization

  PROVIDERS = %w[openai].freeze

  attr_accessor :clear_provider_api_key

  validates :provider_name, inclusion: { in: PROVIDERS }
  validates :provider_model, presence: true

  before_validation :clear_provider_api_key!, if: :clear_provider_api_key?

  def provider_api_key
    return if provider_api_key_ciphertext.blank?

    encryptor.decrypt_and_verify(provider_api_key_ciphertext)
  rescue ActiveSupport::MessageEncryptor::InvalidMessage
    nil
  end

  def provider_api_key=(value)
    self.provider_api_key_ciphertext =
      if value.present?
        self.configured_at = Time.current
        encryptor.encrypt_and_sign(value)
      else
        provider_api_key_ciphertext
      end
  end

  def provider_api_key_configured?
    provider_api_key_ciphertext.present?
  end

  def clear_provider_api_key?
    ActiveModel::Type::Boolean.new.cast(clear_provider_api_key)
  end

  def clear_provider_api_key!
    self.provider_api_key_ciphertext = nil
    self.configured_at = nil
  end

  private
    def encryptor
      secret = Rails.application.secret_key_base
      key = ActiveSupport::KeyGenerator.new(secret).generate_key("ai-setting-provider-api-key", ActiveSupport::MessageEncryptor.key_len)
      ActiveSupport::MessageEncryptor.new(key)
    end
end
