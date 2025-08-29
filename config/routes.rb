Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  # Authentication routes
  post "login", to: "sessions#create"
  post "logout", to: "sessions#destroy"
  post "refresh", to: "sessions#refresh"
  
  # Wallet routes
  get '/wallets/balance', to: 'wallets#balance'
  get '/wallets/transactions', to: 'wallets#transactions'
  post '/wallets/deposit', to: 'wallets#deposit'
  post '/wallets/withdraw', to: 'wallets#withdraw'
  post '/wallets/transfer', to: 'wallets#transfer'
  
  # Stock Price routes
  get '/stock_prices/equities', to: 'stock_prices#equities'
  get '/stock_prices/price/:symbol', to: 'stock_prices#price'
  post '/stock_prices/prices', to: 'stock_prices#prices'
  get '/stock_prices/all', to: 'stock_prices#all'
  get '/stock_prices/portfolio/:user_id', to: 'stock_prices#portfolio'
  get '/stock_prices/portfolio', to: 'stock_prices#portfolio'
  get '/stock_prices/watchlist', to: 'stock_prices#watchlist'
  
  resources :wallets
  
  # API namespace for future expansion
  namespace :api do
    namespace :v1 do
      post "login", to: "sessions#create"
      post "logout", to: "sessions#destroy"
      post "refresh", to: "sessions#refresh"
      resources :wallets do
        member do
          post :deposit
          post :withdraw
          post :transfer
        end
      end
      
      # Stock Price API routes
      get 'stock_prices/equities', to: 'stock_prices#equities'
      get 'stock_prices/price/:symbol', to: 'stock_prices#price'
      post 'stock_prices/prices', to: 'stock_prices#prices'
      get 'stock_prices/all', to: 'stock_prices#all'
      get 'stock_prices/portfolio/:user_id', to: 'stock_prices#portfolio'
      get 'stock_prices/portfolio', to: 'stock_prices#portfolio'
      get 'stock_prices/watchlist', to: 'stock_prices#watchlist'
    end
  end

  # Test route
  get '/test', to: 'test#index'
  
  # Defines the root path route ("/")
  root "test#index"
end
