class CommunicationTemplatesController < ApplicationController
  before_action :set_template, only: %i[edit update]
  before_action :require_communications_management!

  def index
    @communication_templates = current_organization.communication_templates.ordered
  end

  def new
    @communication_template = current_organization.communication_templates.new
  end

  def create
    @communication_template = current_organization.communication_templates.new(template_params)

    if @communication_template.save
      redirect_to communication_templates_path, notice: "Template saved."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @communication_template.update(template_params)
      redirect_to communication_templates_path, notice: "Template updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_template
      @communication_template = current_organization.communication_templates.find(params[:id])
    end

    def template_params
      params.expect(communication_template: [ :name, :slug, :subject, :body ])
    end
end
