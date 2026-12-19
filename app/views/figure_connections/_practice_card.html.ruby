output_buffer << Phlex::HTML.render_in(self) do |html|
  show_figure = local_assigns.fetch(:show_figure, false)
  html.article(class: "connection-card", id: (dom_id(claim, :public_card_for)).to_s) do
    html.p(class: "eyebrow") { practice_predicate_label(claim) }
    html.h3 do
      if show_figure
        concat link_to claim.figure.display_name, figure_path(claim.figure)
      end
      if claim.protocol
        concat " · " if show_figure
        concat link_to claim.protocol.name, protocol_path(claim.protocol)
      elsif !show_figure
        html.plain "General practice"
      end
    end
    if claim.practices.any?
      html.p do
        concat show_figure ? "#{claim.figure.display_name}'s sourced interpretation" : "Connected"
        concat claim.protocol ? " with" : ":"
        html.whitespace
        concat safe_join(claim.practices.map { link_to it.name, practice_path(it), class: "connection-link" }, ", ")
      end
    elsif claim.protocol
      html.p(class: "round-caption") { "No practice interpretation recorded." }
    end
    if claim.interpretation
      html.blockquote { claim.interpretation }
    end
    html.p(class: "round-caption") { relationship_period(claim) }
    if claim.context
      html.p { claim.context }
    end
    concat render "figure_connections/attestations", attestations: claim.attestations
  end
end
