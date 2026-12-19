output_buffer << Phlex::HTML.render_in(self) do |html|
  show_figure = local_assigns.fetch(:show_figure, false)
  html.article(class: "connection-card", id: (dom_id(claim, :public_card_for)).to_s) do
    html.p(class: "eyebrow") { business_predicate_label(claim) }
    html.h3 { show_figure ? link_to(claim.figure.display_name, figure_path(claim.figure)) : link_to(claim.business.name, business_path(claim.business)) }
    html.p(class: "round-caption") do
      concat relationship_period(claim)
      concat " · #{compensation_label(claim)}" if compensation_label(claim)
    end
    if claim.vehicle_name
      html.p do
        html.plain "Through "
        concat claim.vehicle_name
      end
    end
    if claim.compensation_description
      html.p { claim.compensation_description }
    end
    if claim.context
      html.p { claim.context }
    end
    concat render "figure_connections/attestations", attestations: claim.attestations
  end
end
