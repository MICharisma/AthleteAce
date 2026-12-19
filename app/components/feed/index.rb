class Feed::Index < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :current_ace
  register_value_helper :google_sign_in_button

  def initialize(view, query, sport, league)
    @view, @query, @sport, @league = view, query, sport, league
  end

  def view_template
    div(class: "feed-home") { yield }
  end

  def tabs
    header(class: "feed-header") do
      h1(class: "feed-title") { t(".heading") }
      nav(class: "history-tabs", aria: { label: t(".feed_views") }) do
        link_to t(".all"), feed_path(filters), aria: { current: ("page" if @view == "all") }
        link_to t(".my_teams"), feed_path(view: "my_teams", **filters), aria: { current: ("page" if @view == "my_teams") }
      end
    end
  end

  def layout(&)
    div(class: "feed-layout", &)
  end

  def primary(&)
    div(class: "feed-primary", &)
  end

  def search(sports, leagues)
    form_with url: feed_path, method: :get, class: "feed-team-filters", role: "search", id: "feed-filters",
      data: { controller: "feed-filters", action: "turbo:before-morph-element->feed-filters#preserve" } do |form|
      form.hidden_field :view, value: @view
      div(class: "feed-search-control") do
        form.label :q, t(".search_label"), class: "sr-only"
        icon "search", size: 18
        form.search_field :q, value: @query, minlength: 2, maxlength: 80, class: "account-input", placeholder: t(".search_placeholder")
      end
      details(class: "feed-filter-menu", open: @sport.present? || @league.present?) do
        summary(class: "tool-button feed-filter-summary") do
          icon "adjustments-horizontal", size: 18
          span { t(".filters") }
          whitespace
          span(class: "feed-filter-count", aria: { label: t(".active") }) { [ @sport, @league ].compact.size } if @sport || @league
        end
        div(class: "feed-filter-fields") do
          select_filter form, :sport_id, sports, @sport, t(".sport"), t(".all_sports")
          select_filter form, :league_id, leagues, @league, t(".league"), t(".all_leagues")
        end
      end
      form.button type: "submit", class: "tool-button feed-search-button", aria: { label: t(".search_submit") } do
        icon "search", size: 18
        span(class: "feed-search-button-label") { t(".search_submit") }
      end
    end
  end

  def active_filters
    return unless filtered?

    div(class: "feed-active-filters", aria: { label: t(".active_filters") }) do
      chip :q, t(".search_chip", query: @query), t(".clear_search") if @query.present?
      chip :sport_id, @sport.name, t(".clear_named_filter", name: @sport.name) if @sport
      chip :league_id, @league.name, t(".clear_named_filter", name: @league.name) if @league
      link_to t(".clear_filters"), feed_path(view: @view, q: @query.presence), class: "tool-link" if @sport || @league
    end
  end

  def my_teams(teams, pagy, followed_ids, affinity_ids)
    return sign_in_prompt unless current_ace

    section(class: "round-panel", aria: { labelledby: "feed-teams-title" }) do
      h2(id: "feed-teams-title", class: "profile-section-title") { "Your teams" }
      p(class: "round-caption") { "Teams you follow or rate at least +5,000 on Affinity." }
      if teams.any?
        div(class: "feed-team-grid") do
          teams.each do |team|
            render Feed::TeamCard.new(team, following: followed_ids.include?(team.id), affinity: affinity_ids.include?(team.id))
          end
        end
        pagination pagy
      else
        h3 { "No teams match this view." }
        p { "Follow a team or give it an Affinity rating of at least +5,000 to find it here." }
        link_to "Browse teams", teams_path(side: "feed"), class: "tool-link"
      end
    end
  end

  def posts(posts, pagy)
    return empty_feed if posts.empty?

    section(aria: { label: "Shout-outs" }, class: "shout-out-stream") do
      next_path = feed_path(view: @view, **filters, posts_page: pagy.next) if pagy.next
      render ShoutOutStream.new(posts, feed_page: pagy, next_path: next_path)
    end
  end

  def play_preview
    section(class: "round-panel feed-play-preview") do
      p(class: "eyebrow") { "From Play" }
      h2(class: "profile-section-title") { "Know every name" }
      p { "Try one Team Match question, no account needed." }
      link_to "Try", play_preview_path, class: "game-button"
    end
  end

  def writing_tools
    aside(class: "feed-writing-rail", aria: { label: t(".tools") }) do
      div(class: "feed-writing-panel") do
        link_to new_shout_out_draft_path, class: "game-button feed-write-button" do
          icon "script", size: 18
          span { t(".write") }
        end
        if current_ace
          nav(class: "feed-writing-links", aria: { label: t(".your_tools") }) do
            tool "script", t(".my_drafts"), shout_out_drafts_path
            tool "history", t(".my_shout_outs"), shout_outs_path
            tool "receipt", t(".credit_wallet"), wallet_path
          end
        end
      end
    end
  end

  private

  def filters
    { q: @query.presence, sport_id: @sport&.id, league_id: @league&.id }
  end

  def filtered?
    @query.present? || @sport || @league
  end

  def select_filter(form, field, choices, selected, label, blank)
    div do
      form.label field, label
      form.collection_select field, choices, :id, :name, { include_blank: blank, selected: selected&.id }
    end
  end

  def chip(key, text, label)
    link_to feed_path(view: @view, **filters.except(key)), class: "feed-filter-chip", aria: { label: label } do
      span { text }
      icon "x", size: 14
    end
  end

  def tool(glyph, label, path)
    link_to path do
      icon glyph, size: 17
      span { label }
    end
  end

  def sign_in_prompt
    section(class: "round-panel") do
      h2(class: "profile-section-title") { "Find your teams here" }
      p { "Sign in to see teams you follow and rate highly." }
      if (google = google_sign_in_button)
        raw google
      else
        link_to "Sign in", new_ace_session_path, class: "game-button"
      end
    end
  end

  def empty_feed
    section(class: "shell-empty") do
      icon "star", size: 40
      h2 { filtered? ? "No matching shout-outs." : "No shout-outs yet." }
      p { filtered? ? "Try another search or reset this view." : "Get to know the players and teams around the leagues." }
      div(class: "page-actions") do
        if filtered?
          link_to "Reset view", feed_path(view: @view), class: "tool-button"
        end
        link_to "Browse players", players_path(side: "feed"), class: "tool-button"
        link_to "Browse teams", teams_path(side: "feed"), class: "tool-button"
      end
    end
  end
end
