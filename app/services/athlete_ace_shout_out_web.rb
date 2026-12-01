class AthleteAceShoutOutWeb < ShoutOutsWeb
  def self.current_account(controller)
    controller.send(:current_ace)
  end

  def self.authenticate!(controller)
    controller.send(:authenticate_ace!)
  end

  def self.require_posting_access!(controller)
    controller.send(:require_posting_access!)
  end

  def self.remember_entry(controller, path)
    controller.send(:store_location_for, :ace, path) unless current_account(controller)
  end

  def self.visitor_token(controller)
    return if controller.request.headers["X-Sec-Purpose"] == "prefetch" || controller.send(:ahoy).exclude?

    controller.send(:ahoy).visitor_token
  end

  def self.quick_targets(account)
    engaged_ids = account.engagements.where(engageable_type: "Player").where.not(kind: "hide").select(:engageable_id)
    Player.visible_to(account).where(id: engaged_ids).by_name.limit(8)
  end

  def self.target_groups(query, account)
    groups = ShellSearch.new(query: query, side: "feed", ace: account).groups.slice("Players", "Teams")
    players = groups.fetch("Players", []).select { |player| ShoutOuts::TargetHandler.for(player).selectable_by?(account) }
    groups["Players"] = players
    activations = Activation.where(player: players).joins(campaign: :season)
      .includes(:player, campaign: [:team, { season: :year }])
      .order("seasons.start_date DESC NULLS LAST", id: :asc).limit(ShellSearch::LIMIT)
    groups[I18n.t("shout_out_drafts.targets.player_seasons")] = activations.to_a
    groups
  end

  def self.header(view, title, &block)
    view.browse_header title, eyebrow: "Feed", &block
  end

  def self.identity(view, account)
    view.ace_identity(account)
  end

  def self.avatar(view, record)
    view.entity_avatar(record)
  end

  def self.icon(view, name)
    view.icon(name, size: 16)
  end

  def self.palette(view, handler)
    team = handler&.context(:team)
    view.team_palette_style(team.primary_color, team.text_color, team.secondary_color) if team
  end

  def self.sign_in_path(view)
    view.new_ace_session_path
  end

  def self.target_search_label
    "Search players and teams"
  end

  def self.empty_targets_message
    "No matching players or teams."
  end

  def self.choose_target_label
    I18n.t("shout_out_drafts.form.choose_target")
  end

  def self.submission_partial
    "shout_out_drafts/submission"
  end

  def self.bid_cents(params)
    UsdAmount.parse(params[:bid])
  end

  def self.boosts?
    true
  end
end
