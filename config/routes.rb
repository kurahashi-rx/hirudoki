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

  # Active Storage の直接アップロードは使わない。未ログインでもファイルを置けるので塞ぐ（画像の表示の入口は残す）
  post "rails/active_storage/direct_uploads", to: ->(_env) { [ 404, {}, [] ] }

  namespace :admin do
    get "login" => "sessions#new"
    post "login" => "sessions#create"
    delete "logout" => "sessions#destroy"
    resources :bentos do
      resource :sale, only: :update, module: :bentos
    end
    resources :delivery_areas, only: %i[index new create edit update] do
      resource :activation, only: :update, module: :delivery_areas
    end
    resources :daily_menus, only: %i[index new create]
    resources :orders, only: :index
  end

  # Defines the root path route ("/")
  root "pages#home"
end
