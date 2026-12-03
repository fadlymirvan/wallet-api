Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
  post "register", to: "registrations#create"
  post "login", to: "sessions#create"
  get "me", to: "sessions#show"
  delete "logout", to: "sessions#destroy"

  post "transactions/credit", to: "wallet_transactions#credit"
  post "transactions/debit", to: "wallet_transactions#debit"
  post "transactions/transfer", to: "wallet_transactions#transfer"
  get "stocks", to: "stocks#index"
  get "stocks/price", to: "stocks#price"
  get "stocks/prices", to: "stocks#prices"
  get "stocks/price_all", to: "stocks#price_all"
  get "stocks/holdings", to: "stocks#holdings"
  post "stocks/:symbol/buy", to: "stocks#buy", constraints: { symbol: /[^\/]+/ }
  post "stocks/:symbol/sell", to: "stocks#sell", constraints: { symbol: /[^\/]+/ }

  resources :wallets, only: %i[index show] do
    resources :transactions, only: %i[index], controller: "wallet_transactions"
  end
end
