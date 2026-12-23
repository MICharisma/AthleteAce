Rails.application.routes.draw do
  unless Rails.env.production?
    get "design/tokens" => "design#tokens", as: :design_tokens
    get "design/stadium" => "design#stadium", as: :design_stadium
  end
end
