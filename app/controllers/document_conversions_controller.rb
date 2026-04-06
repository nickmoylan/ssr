class DocumentConversionsController < ApplicationController
  before_action :require_document_management!
  before_action :set_document

  def create
    conversion = @document.request_conversion!(target_format: conversion_params[:target_format], requested_by: current_member)

    redirect_to @document, notice: "#{conversion.target_format.upcase} conversion queued."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @document, alert: error.record.errors.full_messages.to_sentence
  end

  private
    def set_document
      @document = current_organization.documents.find(params[:document_id])
    end

    def conversion_params
      params.expect(document_conversion: [ :target_format ])
    end
end
