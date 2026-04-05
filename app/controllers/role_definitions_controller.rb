class RoleDefinitionsController < ApplicationController
  before_action :set_role_definition, only: %i[edit update]
  before_action :require_people_management!

  def index
    @role_definitions = current_organization.role_definitions.ordered
    @role_definition = current_organization.role_definitions.new(active: true)
  end

  def new
    redirect_to role_definitions_path
  end

  def create
    @role_definition = current_organization.role_definitions.new(role_definition_params)

    if @role_definition.save
      redirect_to role_definitions_path, notice: "Role saved."
    else
      @role_definitions = current_organization.role_definitions.ordered
      render :index, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @role_definition.update(role_definition_params)
      redirect_to role_definitions_path, notice: "Role updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_role_definition
      @role_definition = current_organization.role_definitions.find(params[:id])
    end

    def role_definition_params
      params.expect(role_definition: [ :name, :canonical_kind, :category, :officer, :position, :active ])
    end
end
