Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
  post "register", to: "registrations#create"
  post "transactions/credit",   to: "wallet_transactions#credit"
  post "transactions/debit",    to: "wallet_transactions#debit"
  post "transactions/transfer", to: "wallet_transactions#transfer"

  resource :session, only: %i[show create destroy]
  resources :wallets, only: %i[index show] do
    resources :transactions, only: %i[index], controller: "wallet_transactions"
  end
end
