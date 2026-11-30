module ShoutOutsHelper
  REACTION_ICONS = { "fire" => "flame", "love" => "heart", "legend" => "medal" }.freeze

  def shout_out_target(target, label, link: true)
    avatar = ShoutOuts::TargetHandler.for(target).avatar if target
    name = target && link ? link_to(label, target, class: "shout-out-target-link") : label
    copy = tag.div class: "shout-out-target-copy" do
      tag.p(target ? target.model_name.human : t("shout_outs.card.fallback"), class: "eyebrow entity-kind", data: target ? { entity: target.model_name.singular } : {}) +
        tag.h2(name, class: "shout-out-target-name")
    end
    tag.div safe_join([ (entity_avatar(avatar) if avatar), copy ].compact), class: "shout-out-target",
      data: target ? { entity: target.model_name.singular } : {}
  end

  def shout_out_card_targets(post, preview:)
    return shout_out_target(nil, t("shout_out_drafts.form.choose_target")) if post.target_links.empty?

    safe_join post.target_links.map { |link|
      handler = link.handler
      shout_out_target(handler&.target, link.name || handler&.label || post.target_name, link: !preview)
    }
  end

  def shout_out_card_team(post, preview:)
    link = post.target_links.first
    preview ? link&.handler&.placement&.fetch(:team, nil) : link&.team
  end

  def shout_out_history_summary(post)
    parts = [ post.moderation_status.humanize, post.funding_status.humanize, number_to_currency(post.bid_cents / 100.to_d) ]
    parts << t("shout_outs.show.boosted_by", amount: number_to_currency(post.boosted_cents / 100.to_d)) if post.boosted_cents.positive?
    parts << tag.span(t("shout_outs.show.views_count", count: post.views_count), data: { views: true }) if post.live? || post.views_count.positive?
    safe_join parts, " · "
  end

  def suggested_boost_amounts(available_cents)
    return [] unless available_cents.positive?
    return [ available_cents ] if available_cents < 100

    presets = [ 100, 200, 400 ].select { |amount| amount <= available_cents }
    extra = (50..[ available_cents, 500 ].min).step(50).to_a - presets
    presets + [ extra.sample ]
  end

  def shout_out_palette(team)
    team_palette_style(team.primary_color, team.text_color, team.secondary_color) if team
  end

  # Some blasts paint a glint or glow over the glyphs, so the words ride twice:
  # once to read and once, hidden from assistive technology, to light.
  def shout_out_lettering(text, data: {})
    tag.span(text, class: "shout-out-message-text", data: data) +
      tag.span(text, class: "shout-out-message-shine", aria: { hidden: true }, data: data)
  end

  def shout_out_reaction_preview(kind)
    label = ShoutOutReaction::KINDS.fetch(kind)
    tag.button type: "button", class: "shout-out-reaction", disabled: true, aria: { label: "#{label}, 0" } do
      icon(REACTION_ICONS.fetch(kind), size: 16) + tag.span(label) + tag.span(0, class: "shout-out-reaction-count")
    end
  end

  def shout_out_reaction_control(post, kind, reactions)
    label = ShoutOutReaction::KINDS.fetch(kind)
    count = reactions.count(post, kind)
    content = icon(REACTION_ICONS.fetch(kind), size: 16) + tag.span(label) + tag.span(count, class: "shout-out-reaction-count")
    if current_ace
      selected = reactions.selected?(post, kind)
      button_to(shout_out_shout_out_reaction_path(post, kind), method: selected ? :delete : :put,
        class: "shout-out-reaction", aria: { pressed: selected, label: "#{label}, #{count}" }) { content }
    else
      link_to(new_ace_session_path, class: "shout-out-reaction", aria: { label: t("shout_outs.card.sign_in_to_react", label: label, count: count) }) { content }
    end
  end
end
