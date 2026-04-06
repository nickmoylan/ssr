class RemovePasswordDigestFromMembers < ActiveRecord::Migration[8.1]
  def change
    remove_column :members, :password_digest, :string
  end
end
