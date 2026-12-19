output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "#{@organization_affiliation.team.name} Organization Affiliation"
  html.div(class: "w-full space-y-8") do
    concat browse_header "#{@organization_affiliation.team.name} Organization Affiliation"
    html.section(class: "related-section") do
      html.p(class: "mt-3 text-lg text-ink-2") do
        html.plain "Part of"
        concat link_to @organization_affiliation.organization.name, organization_path(@organization_affiliation.organization), class: "font-semibold text-accent-text hover:underline"
      end
    end
    html.div(class: "grid grid-cols-1 gap-6 lg:grid-cols-2") do
      html.section(class: "rounded-card border border-line bg-surface p-6") do
        html.h2(class: "profile-section-title") { "Affiliation Details" }
        html.dl(class: "mt-5 space-y-4") do
          html.div(class: "rounded-card bg-surface-2 p-4") do
            html.dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { "Organization" }
            html.dd(class: "mt-2 text-lg font-semibold text-ink") { link_to @organization_affiliation.organization.name, @organization_affiliation.organization }
          end
          html.div(class: "rounded-card bg-surface-2 p-4") do
            html.dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { "Team" }
            html.dd(class: "mt-2 text-lg font-semibold text-ink") { link_to @organization_affiliation.team.name, @organization_affiliation.team }
          end
          html.div(class: "rounded-card bg-surface-2 p-4") do
            html.dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { "Start Date" }
            html.dd(class: "mt-2 text-lg font-semibold text-ink") { @organization_affiliation.start_date&.strftime("%B %d, %Y") || "Unknown" }
          end
          html.div(class: "rounded-card bg-surface-2 p-4") do
            html.dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { "End Date" }
            html.dd(class: "mt-2 text-lg font-semibold text-ink") { @organization_affiliation.end_date&.strftime("%B %d, %Y") || "Present" }
          end
        end
      end
      html.section(class: "rounded-card border border-line bg-surface p-6") do
        html.h2(class: "profile-section-title") { "Context" }
        html.dl(class: "mt-5 space-y-4") do
          if @organization_affiliation.team.league.present?
            html.div(class: "rounded-card bg-surface-2 p-4") do
              html.dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { "League" }
              html.dd(class: "mt-2 text-lg font-semibold text-ink") { link_to @organization_affiliation.team.league.name, @organization_affiliation.team.league }
            end
          end
          if @organization_affiliation.sport.present?
            html.div(class: "rounded-card bg-surface-2 p-4") do
              html.dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { "Sport" }
              html.dd(class: "mt-2 text-lg font-semibold text-ink") { link_to @organization_affiliation.sport.name, @organization_affiliation.sport }
            end
          end
          if @organization_affiliation.details.present?
            html.div(class: "rounded-card bg-surface-2 p-4") do
              html.dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { "Details" }
              html.dd(class: "mt-2 text-sm text-ink-2") do
                html.pre(class: "browse-json") { JSON.pretty_generate(@organization_affiliation.details) }
              end
            end
          end
        end
      end
    end
  end
end
