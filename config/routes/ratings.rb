Rails.application.routes.draw do
  resources :ratings
  resource :spectrum_preference, only: :update
  resources :spectrums do
    resources :ratings, only: [:index]
  end
  
  Rails.application.config.ratable_models.each do |model_name|
    resources model_name.underscore.pluralize.to_sym, only: [] do
      resources :ratings, only: [:new, :create] do
        collection do
          get :for_spectrums
          get :dimension
          post :suggest_dimensions
        end
      end
    end
  end
end
