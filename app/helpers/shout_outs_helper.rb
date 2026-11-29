module ShoutOutsHelper
  REACTION_ICONS = { "fire" => "flame", "love" => "heart", "legend" => "medal" }.freeze

  def shout_out_target(post, link: true, data: {})
    target = post.target
    name = target && link ? link_to(post.target_name, target, class: "shout-out-target-link") : post.target_name
    copy = tag.div class: "shout-out-target-copy" do
      tag.p(target ? target.model_name.human : t("shout_outs.card.fallback"), class: "eyebrow entity-kind", data: target ? { entity: target.model_name.singular } : {}) +
        tag.h2(name, class: "shout-out-target-name")
    end
    tag.div safe_join([ (entity_avatar(target) if target), copy ].compact), class: "shout-out-target",
      data: data.merge(target ? { entity: target.model_name.singular } : {})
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
