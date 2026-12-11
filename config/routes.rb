require "sidekiq/web"

Rails.application.routes.draw do
  devise_for :users

  authenticated :user do
    root to: "dashboard#index", as: :authenticated_root
  end

  unauthenticated do
    root to: "demo#show"
  end

  get "demo" => "demo#show"

  get "verify/:digest", to: "certificate_verifications#show",
                        as: :verify_certificate,
                        constraints: { digest: /[0-9a-f]{64}/ }

  namespace :admin do
    resources :accounts, only: [ :index, :show, :new, :create, :edit, :update ]
    resources :layers, only: [ :index, :edit, :update ]
  end

  resource :credits, only: [ :show ]

  resources :leads, only: [ :index, :show ] do
    member do
      post :rerun
    end
  end
  resources :pixels, only: [ :index, :show, :new, :create, :edit, :update ]
  resources :consent_certificates, only: [ :show ]

  namespace :pixel, module: :pixels do
    post "visit", to: "visits#create"
    resources :leads, only: [ :create ] do
      member do
        get :activity
      end
    end
  end

  authenticate :user, ->(user) { user.super_admin? } do
    mount Sidekiq::Web => "/sidekiq"
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
