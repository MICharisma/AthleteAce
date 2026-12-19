output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Edit attestation"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to claim", admin_figure_claim_path(params[:kind], @claim), class: "tool-link"
    html.render PageHeading.new("Edit #{@attestation.entity_code}", eyebrow: "Admin · Figure claims · Evidence") do
      html.p { figure_claim_summary(@claim) }
    end
    concat render "form"
  end
end
