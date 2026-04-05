class BackfillDefaultOperationalRoles < ActiveRecord::Migration[8.1]
  def up
    Organization.find_each do |organization|
      OperationalRoleDefinition.ensure_defaults_for!(organization)
    end
  end

  def down
  end
end
