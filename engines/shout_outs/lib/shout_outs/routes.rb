module ShoutOuts
  module Routes
    def self.draw(mapper, feed_controller: "shout_out_feed", permalink_controller: "shout_out_permalinks",
      submissions_controller: "shout_out_submission", checkout: false)
      mapper.instance_exec do
        get "feed", to: "#{feed_controller}#index", as: :feed
        resources :feed_posts, controller: permalink_controller, path: "feed/posts", only: :show
        resources :shout_outs, controller: submissions_controller, only: [:index, :show, :create] do
          post :pay, on: :member if checkout
          post :copy_to_draft, on: :member
          resources :shout_out_reports, path: "reports", only: [:new, :create]
          resources :shout_out_boosts, path: "boosts", only: [:create, :destroy] if checkout
          resources :shout_out_reactions, path: "reactions", param: :kind, only: [:update, :destroy]
        end
        resources :shout_out_drafts, path: "feed/drafts", except: :show do
          collection { get :targets }
        end
      end
    end
  end
end
