output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Edit #{@claim.entity_code}"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to claim", admin_figure_claim_path(params[:kind], @claim), class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") do
          html.plain "Admin · Figure claims · "
          concat figure_claim_status(@claim)
        end
        html.h1(class: "page-title") { "Edit claim" }
        html.p do
          concat figure_claim_summary(@claim)
          html.plain " · "
          concat @claim.entity_code
          html.plain " · revision "
          concat @claim.moderation_revision
        end
      end
    end
    concat render "form"
  end
end
