Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  get "login" => "sessions#new"
  post "login" => "sessions#create"
  delete "logout" => "sessions#destroy"
  get "signup" => "users#new"
  post "signup" => "users#create"
  get "mypage" => "mypage#show"
  get "menus" => "menus#index"
  resources :orders, only: %i[new create show]

  namespace :admin do
    get "login" => "sessions#new"
    post "login" => "sessions#create"
    delete "logout" => "sessions#destroy"
    resources :bentos do
      resource :sale, only: :update, module: :bentos
    end
    resources :delivery_areas, only: %i[index new create]
    resources :daily_menus, only: %i[index new create]
    resources :orders, only: :index
  end

  # Defines the root path route ("/")
  root "pages#home"
end
