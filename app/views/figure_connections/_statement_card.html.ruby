output_buffer << Phlex::HTML.render_in(self) do |html|
  show_figure = local_assigns.fetch(:show_figure, false)
  html.article(class: "connection-card", id: (dom_id(claim, :public_card_for)).to_s) do
    html.p(class: "eyebrow") do
      concat FigureConnectionsHelper::ATTRIBUTIONS.fetch(claim.attribution_kind)
      if claim.topic
        html.plain " · "
        concat link_to claim.topic.name, topic_path(claim.topic), class: "connection-link"
      end
    end
    if show_figure
      html.h3 { link_to claim.figure.display_name, figure_path(claim.figure) }
    end
    html.blockquote(class: ('connection-quote' if claim.direct_quote?).to_s) { claim.direct_quote? ? "“#{claim.text}”" : claim.text }
    html.p(class: "round-caption") do
      if claim.observer_characterization?
        html.plain "Said about "
        concat claim.figure.display_name
        html.plain " by "
        concat claim.observer ? link_to(claim.observer.display_name, figure_path(claim.observer), class: "tool-link") : claim.observer_name
      elsif claim.attributed_paraphrase?
        html.plain "Paraphrase of "
        concat claim.figure.display_name
        html.plain ", not their exact words"
      else
        html.plain "In "
        concat claim.figure.display_name
        html.plain "'s words"
      end
      html.plain " · "
      concat claim.statement_date || "Date unknown"
      concat " · as #{claim.staff_tenure.title}, #{claim.staff_tenure.organization.name}" if claim.staff_tenure
    end
    if claim.figure_practice_relationship&.published?
      html.p(class: "round-caption") do
        html.plain "About: "
        concat link_to [ claim.figure_practice_relationship.protocol&.name, claim.figure_practice_relationship.practices.map(&:name).to_sentence.presence ].compact.join(" as "), figure_path(claim.figure, anchor: "practices"), class: "tool-link"
      end
    end
    if claim.context
      html.p { claim.context }
    end
    concat render "figure_connections/attestations", attestations: claim.attestations
  end
end
