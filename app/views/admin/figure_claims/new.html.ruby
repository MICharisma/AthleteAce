output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "New #{params[:kind]} claim"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to claims", admin_figure_claims_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Figure claims" }
        html.h1(class: "page-title") do
          html.plain "New "
          concat({ "business" => "business tie", "practice" => "practice relationship", "statement" => "statement" }.fetch(params[:kind]))
        end
        html.p { "New claims start pending. Add evidence, then publish." }
      end
    end
    concat render "form"
  end
end
