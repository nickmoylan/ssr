class BackfillDefaultWorkspaceSetup < ActiveRecord::Migration[8.1]
  def up
    Organization.find_each do |organization|
      MembershipClass.ensure_defaults_for!(organization)
      RoleDefinition.ensure_defaults_for!(organization)
      Group.ensure_defaults_for!(organization)
      OperationalRoleDefinition.ensure_defaults_for!(organization)
      (organization.document_setting || organization.build_document_setting).save! unless organization.document_setting&.persisted?
      DocumentType.ensure_defaults_for!(organization)
      DocumentCategory.ensure_defaults_for!(organization)
    end
  end

  def down
  end
end
