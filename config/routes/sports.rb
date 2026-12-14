Rails.application.routes.draw do
  resources :sports, only: [:index, :show]
  resources :leagues, only: [:index, :show]
  resources :conferences, only: [:index, :show]
  resources :divisions, only: [:index, :show]
  resources :teams, only: [:index, :show]
  resources :players, only: [ :index, :show ] do
    resources :shout_outs, only: :index, module: :players
  end
  resources :figures, only: :show
  resources :businesses, only: [:index, :show]
  resources :practices, only: [:index, :show]
  resources :protocols, only: [:index, :show]
  resources :topics, only: [:index, :show]
  resources :organizations, only: [:index, :show]
  
  resources :memberships, only: [:index, :show]
  resources :organization_affiliations, only: [:index, :show]
  
  resources :seasons, only: [:index, :show]
  resources :years, only: [:index, :show]
  resources :campaigns, only: [:index, :show]
  resources :contests, only: [:index, :show]
  resources :games, only: [ :index, :show ]
  
  resources :contracts, only: [:index, :show]
  resources :activations, only: [:index, :show]
  
  resources :countries, only: [:index, :show]
  resources :states, only: [:index, :show]
  resources :cities, only: [:index, :show]
  resources :stadiums, only: [:index, :show]
  
  resources :federations, only: [:index, :show]
end
