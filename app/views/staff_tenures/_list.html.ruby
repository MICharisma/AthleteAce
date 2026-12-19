output_buffer << Phlex::HTML.render_in(self) do |html|
  html.section(class: "round-panel", "aria-label": "Coaches, staff and broadcasters") do
    html.h2(class: "profile-section-title") { "Coaches, staff and broadcasters" }
    if staff_tenures.any?
      html.ul(class: "wallet-history") do
        staff_tenures.each do |tenure|
          html.li(id: (dom_id(tenure)).to_s) do
            html.p do
              concat link_to tenure.figure.display_name, figure_path(tenure.figure), class: "tool-link"
              html.plain " · "
              concat tenure.title
              html.plain " · "
              concat tenure.role.humanize
            end
            html.p do
              concat link_to tenure.organization.name, organization_path(tenure.organization), class: "tool-link"
              if tenure.team
                html.plain " · Team context: "
                concat link_to tenure.team.name, team_path(tenure.team, tab: "staff"), class: "tool-link"
              else
                html.plain " · Organization-wide"
              end
            end
            html.p(class: "round-caption") do
              concat tenure.start_date.presence || "Unknown start"
              html.plain " to "
              concat tenure.end_date.presence || (tenure.ongoing? ? "Present" : "Unknown end")
            end
            if tenure.source["url"].present?
              html.p(class: "round-caption") do
                html.plain "Source: "
                concat tenure.source["title"].presence || "Appointment record"
              end
              concat external_link_to tenure.source["url"], class: "tool-link"
            elsif tenure.source["title"].present?
              html.p(class: "round-caption") do
                html.plain "Source: "
                concat tenure.source["title"]
              end
            end
          end
        end
      end
    else
      html.p(class: "round-caption") { "No coaching, staff or broadcasting appointments recorded." }
    end
  end
end
