output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Claim identities"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to claims", admin_figure_claims_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Figure claims" }
        html.h1(class: "page-title") { "Businesses, practices, protocols & topics" }
        html.p { "Claims point at these records. Same-name records stay separate; give a materially different method its own Protocol." }
      end
    end
    { "business" => "Businesses", "practice" => "Practices", "protocol" => "Protocols", "topic" => "Topics" }.each do |kind, title|
      html.section(class: "round-panel", "aria-labelledby": "identities-#{kind}") do
        html.h2(id: "identities-#{kind}", class: "profile-section-title") do
          concat title
          html.plain " ("
          concat @records[kind].size
          html.plain ")"
        end
        concat link_to "Add #{kind}", admin_new_claim_identity_path(kind), class: "tool-button"
        html.ul(class: "wallet-history") do
          @records[kind].each do |record|
            html.li do
              concat record.name
              html.plain " · "
              html.span(class: "round-caption") { record.entity_code }
              if record.try(:routine).present?
                html.p { record.routine }
              end
            end
          end
        end
      end
    end
  end
end
