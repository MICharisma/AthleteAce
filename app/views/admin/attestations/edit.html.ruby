output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Edit attestation"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to claim", admin_figure_claim_path(params[:kind], @claim), class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Figure claims · Evidence" }
        html.h1(class: "page-title") { "Edit #{@attestation.entity_code}" }
        html.p { figure_claim_summary(@claim) }
      end
    end
    concat render "form"
  end
end
