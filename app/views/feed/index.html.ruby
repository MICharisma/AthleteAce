output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @view == "my_teams" ? t(".my_teams") : t(".title")
  turbo_refreshes_with method: :morph, scroll: :preserve
  concat turbo_stream_from "public_shout_outs"
  html.div(class: "feed-home") do
    html.header(class: "feed-header") do
      html.h1(class: "feed-title") { t(".heading") }
      html.nav(class: "history-tabs", aria: { label: t(".feed_views") }) do
        concat link_to t(".all"), feed_path(q: @query.presence, sport_id: @sport&.id, league_id: @league&.id), aria: { current: @view == "all" ? "page" : nil }
        concat link_to t(".my_teams"), feed_path(view: "my_teams", q: @query.presence, sport_id: @sport&.id, league_id: @league&.id), aria: { current: @view == "my_teams" ? "page" : nil }
      end
    end
    html.div(class: "feed-layout") do
      html.div(class: "feed-primary") do
        concat(form_with url: feed_path, method: :get, class: "feed-team-filters", role: "search", id: "feed-filters", data: { controller: "feed-filters", action: "turbo:before-morph-element->feed-filters#preserve" } do |form|
          concat form.hidden_field :view, value: @view
          html.div(class: "feed-search-control") do
            concat form.label :q, t(".search_label"), class: "sr-only"
            concat icon "search", size: 18
            concat form.search_field :q, value: @query, minlength: 2, maxlength: 80, class: "account-input", placeholder: t(".search_placeholder")
          end
          html.details(class: "feed-filter-menu", open: (@sport.present? || @league.present? ? true : nil)) do
            html.summary(class: "tool-button feed-filter-summary") do
              concat icon "adjustments-horizontal", size: 18
              html.span { t(".filters") }
              html.whitespace
              html.span(class: "feed-filter-count", aria: { label: t(".active") }) { [ @sport, @league ].compact.size } if @sport || @league
            end
            html.div(class: "feed-filter-fields") do
              html.div do
                concat form.label :sport_id, t(".sport")
                concat form.collection_select :sport_id, @sports, :id, :name, { include_blank: t(".all_sports"), selected: @sport&.id }
              end
              html.div do
                concat form.label :league_id, t(".league")
                concat form.collection_select :league_id, @leagues, :id, :name, { include_blank: t(".all_leagues"), selected: @league&.id }
              end
            end
          end
          concat(form.button type: "submit", class: "tool-button feed-search-button", aria: { label: t(".search_submit") } do
            concat icon "search", size: 18
            html.span(class: "feed-search-button-label") { t(".search_submit") }
          end)
        end)
        if @query.present? || @sport || @league
          html.div(class: "feed-active-filters", aria: { label: t(".active_filters") }) do
            if @query.present?
              concat(link_to feed_path(view: @view, sport_id: @sport&.id, league_id: @league&.id), class: "feed-filter-chip", aria: { label: t(".clear_search") } do
                html.span { t(".search_chip", query: @query) }
                concat icon "x", size: 14
              end)
            end
            if @sport
              concat(link_to feed_path(view: @view, q: @query.presence, league_id: @league&.id), class: "feed-filter-chip", aria: { label: t(".clear_named_filter", name: @sport.name) } do
                html.span { @sport.name }
                concat icon "x", size: 14
              end)
            end
            if @league
              concat(link_to feed_path(view: @view, q: @query.presence, sport_id: @sport&.id), class: "feed-filter-chip", aria: { label: t(".clear_named_filter", name: @league.name) } do
                html.span { @league.name }
                concat icon "x", size: 14
              end)
            end
            concat link_to t(".clear_filters"), feed_path(view: @view, q: @query.presence), class: "tool-link" if @sport || @league
          end
        end
        if @view == "my_teams"
          if current_ace
            html.section(class: "round-panel", "aria-labelledby": "feed-teams-title") do
              html.h2(id: "feed-teams-title", class: "profile-section-title") { "Your teams" }
              html.p(class: "round-caption") { "Teams you follow or rate at least +5,000 on Affinity." }
              if @teams.any?
                html.div(class: "feed-team-grid") do
                  @teams.each do |team|
                    html.article(class: "feed-team-card", "aria-label": team.name.to_s) do
                      concat record_identity team
                      html.p(class: "round-caption") { team.league.name }
                      html.div(class: "profile-chips") do
                        if @followed_ids.include?(team.id)
                          html.span { "Following" }
                        end
                        if @affinity_ids.include?(team.id)
                          html.span { "High Affinity" }
                        end
                      end
                      concat link_to "Practice team", new_game_round_path(team_id: team.id), class: "tool-button", aria: { label: "Practice #{team.name}" }
                    end
                  end
                end
                concat raw(@pagy.series_nav) if @pagy.pages > 1
              else
                html.h3 { "No teams match this view." }
                html.p { "Follow a team or give it an Affinity rating of at least +5,000 to find it here." }
                concat link_to "Browse teams", teams_path(side: "feed"), class: "tool-link"
              end
            end
          else
            html.section(class: "round-panel") do
              html.h2(class: "profile-section-title") { "Find your teams here" }
              html.p { "Sign in to see teams you follow and rate highly." }
              concat google_sign_in_button || link_to("Sign in", new_ace_session_path, class: "game-button")
            end
          end
        end
        if @posts&.any?
          html.section("aria-label": "Shout-outs", class: "shout-out-stream") do
            html.p(class: "round-caption") { "Newer posts and higher bids have a better chance of appearing first." }
            reactions = ShoutOutReactionSummary.new(posts: @posts, account: current_ace)
            next_path = feed_path(view: @view, q: @query.presence, sport_id: @sport&.id, league_id: @league&.id, posts_page: @posts_pagy.next) if @posts_pagy.next
            concat render "posts_page", posts: @posts, pagy: @posts_pagy, reactions: reactions, next_path: next_path
          end
        elsif @posts
          filtered = @query.present? || @sport || @league
          html.section(class: "shell-empty") do
            concat icon "star", size: 40
            html.h2 { filtered ? "No matching shout-outs." : "No shout-outs yet." }
            html.p { filtered ? "Try another search or reset this view." : "Get to know the players and teams around the leagues." }
            html.div(class: "page-actions") do
              if filtered
                concat link_to "Reset view", feed_path(view: @view), class: "tool-button"
              end
              concat link_to "Browse players", players_path(side: "feed"), class: "tool-button"
              concat link_to "Browse teams", teams_path(side: "feed"), class: "tool-button"
            end
          end
        end
        unless current_ace
          html.section(class: "round-panel feed-play-preview") do
            html.p(class: "eyebrow") { "From Play" }
            html.h2(class: "profile-section-title") { "Know every name" }
            html.p { "Try one Team Match question, no account needed." }
            concat link_to "Try", play_preview_path, class: "game-button"
          end
        end
      end
      html.aside(class: "feed-writing-rail", aria: { label: t(".tools") }) do
        html.div(class: "feed-writing-panel") do
          concat(link_to new_shout_out_draft_path, class: "game-button feed-write-button" do
            concat icon "script", size: 18
            html.span { t(".write") }
          end)
          if current_ace
            html.nav(class: "feed-writing-links", aria: { label: t(".your_tools") }) do
              concat(link_to shout_out_drafts_path do
                concat icon "script", size: 17
                html.span { t(".my_drafts") }
              end)
              concat(link_to shout_outs_path do
                concat icon "history", size: 17
                html.span { t(".my_shout_outs") }
              end)
              concat(link_to wallet_path do
                concat icon "receipt", size: 17
                html.span { t(".credit_wallet") }
              end)
            end
          end
        end
      end
    end
  end
end
