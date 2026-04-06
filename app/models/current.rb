class Current < ActiveSupport::CurrentAttributes
  attribute :user, :member, :organization, :organization_membership
end
