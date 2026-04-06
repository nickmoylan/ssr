Rails.application.routes.draw do
  resource :registration, only: %i[new create]
  resource :session, only: %i[new create destroy]
  resource :onboarding, only: %i[show update]
  resource :organization, only: :update
  resources :organization_memberships, only: [] do
    member do
      patch :switch
    end
  end
  get "dashboard", to: "dashboard#show", as: :dashboard
  get "up" => "rails/health#show", as: :rails_health_check

  resources :members
  resources :notifications, only: %i[index update] do
    collection do
      patch :mark_all_read
    end
  end
  resources :documents, except: :destroy do
    resources :document_versions, only: :create
    resources :document_conversions, only: :create
  end
  resources :document_links, only: %i[create destroy]
  resources :constitution_documents, except: %i[destroy index new] do
    member do
      post :extract_clauses
      post :refresh_findings
    end

    resources :constitution_clauses, path: "clauses", only: :show
  end
  resources :governance_rule_sets, only: %i[show update] do
    member do
      patch :activate
    end
  end
  resources :clause_mappings, only: %i[create update]
  resources :compliance_findings, path: "compliance", only: %i[index show] do
    collection do
      post :refresh
    end

    resource :compliance_action, only: :create
  end
  resources :disputes, except: :destroy do
    member do
      post :send_step_reminder
    end

    resources :dispute_parties, only: %i[create update]
    resources :dispute_steps, only: %i[create update]
    resource :dispute_decision, only: %i[create update]
  end
  resources :interest_disclosures, path: "interests", except: :destroy do
    resources :interest_register_entries, only: %i[create update]
  end
  resources :officer_appointments, only: %i[index show edit update] do
    collection do
      post :send_reminders
    end
  end
  resources :regulatory_filings, path: "filings", except: :destroy do
    member do
      post :send_reminder
    end

    resource :financial_statement_record, only: %i[show create update]
    resource :annual_return_record, only: %i[show create update]
  end
  resources :ai_runs, only: %i[create show update]
  resources :information_requests, except: :destroy
  resources :capture_sessions, path: "capture", except: :destroy do
    member do
      post :transcribe
    end

    resources :meeting_inputs, only: %i[create update destroy]
    resources :meeting_recordings, only: %i[create destroy]
    resources :meeting_transcripts, only: %i[create edit update] do
      member do
        post :retry
      end
    end
  end
  resources :minute_records, only: %i[show edit update] do
    member do
      patch :circulate
      patch :approve
      post :correct
    end
  end
  resources :meetings, except: :destroy do
    resource :meeting_link, only: %i[create update destroy]
    resource :agm_checklist, only: %i[edit update]
    resources :agenda_items, only: %i[create update destroy]
    resources :minute_entries, only: %i[create update destroy]
    resources :meeting_attendances, only: %i[create update destroy]
  end
  resources :decisions, except: :destroy do
    member do
      patch :refresh_status
    end
  end
  resources :decision_approvals, only: [] do
    member do
      patch :approve
      patch :reject
    end
  end
  resources :action_items, except: :destroy do
    member do
      patch :complete
    end
  end
  resources :operational_events, except: :destroy do
    member do
      post :request_availability
      post :send_assignment_notifications
      post :send_reminders
    end

    resource :availability_response, only: %i[create update]
    resources :operational_requirements, only: %i[create update]
    resources :roster_assignments, only: %i[create update] do
      member do
        patch :accept
        patch :decline
      end
    end
  end
  resources :updates, except: :destroy do
    member do
      get :preview
      patch :publish
    end

    resources :update_deliveries, only: :index
  end

  namespace :settings do
    root "overview#show"

    resource :overview, only: :show, controller: :overview
    resource :general, only: %i[show update], controller: :general
    resource :statutory, only: :show, controller: :statutory
    resources :membership_classes, only: %i[index create edit update]
    resources :role_definitions, only: %i[index create edit update]
    resources :groups, only: %i[index create edit update]
    resources :operational_role_definitions, path: "roster-roles", only: %i[index create edit update]
    resource :communications, only: %i[show update]
    resources :communication_templates, only: %i[new create edit update]
    resource :email, only: :show, controller: :email do
      post :test_delivery, on: :collection
    end
    resource :branding, only: %i[show update], controller: :branding
    resource :documents, only: %i[show update], controller: :documents
    resources :document_types, path: "document-types", only: %i[index create edit update]
    resources :document_categories, path: "document-categories", only: %i[index create edit update]
    resources :registered_office_records, path: "registered-offices", only: %i[create edit update]
    resources :contact_person_records, path: "contact-people", only: %i[create edit update]
    resource :integrations, only: %i[show update]
    resource :xero_connection, only: :destroy, controller: :xero_connection do
      post :connect
      get :callback
    end
    resource :ai, only: %i[show update], controller: :ai
    resource :compliance, only: %i[show update], controller: :compliance
    resources :system_errors, path: "errors", only: %i[index show update]
    resources :jobs, only: %i[index show]
  end

  root "dashboard#show"
end
