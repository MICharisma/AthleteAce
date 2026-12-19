output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @organization.name
  html.div(class: "w-full space-y-8") do
    concat browse_header @organization.name
    html.section(class: "related-section") do
      if @organization.abbreviation.present?
        html.p(class: "mt-3 text-lg font-medium text-ink-2") { @organization.abbreviation }
      end
      if @organization.description.present?
        html.p(class: "mt-4 max-w-3xl text-base leading-7 text-ink-2") { @organization.description }
      end
      if @organization.url.present?
        html.div(class: "mt-4") { external_link_to @organization.url, class: "text-sm font-semibold text-accent-text hover:underline" }
      end
    end
    concat render "staff_tenures/list", staff_tenures: @staff_tenures
    html.div(class: "grid grid-cols-1 gap-8 xl:grid-cols-2") do
      html.section(class: "rounded-card border border-line bg-surface p-6") do
        html.div(class: "mb-5 flex items-end justify-between gap-4 border-b border-line pb-4") do
          html.h2(class: "profile-section-title") { "Current Teams" }
          html.p(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { pluralize(@current_teams.size, "team") }
        end
        if @current_teams.any?
          html.div(class: "grid grid-cols-1 gap-3 sm:grid-cols-2") do
            @current_teams.each do |team|
              concat(link_to team_path(team), class: "rounded-card border border-line bg-surface-2 px-4 py-4 transition hover:border-line-2 hover:bg-surface" do
                concat display_name_with_lazy_logo(team, link: false)
                if (context_label = team_context_label(team, style: :full)).present?
                  html.p(class: "mt-2 text-xs text-ink-3") { context_label }
                end
              end)
            end
          end
        else
          html.p(class: "text-sm text-ink-3") { "No current teams linked to this organization." }
        end
      end
      html.section(class: "rounded-card border border-line bg-surface p-6") do
        html.div(class: "mb-5 flex items-end justify-between gap-4 border-b border-line pb-4") do
          html.h2(class: "profile-section-title") { "Affiliation History" }
          html.p(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { pluralize(@organization.organization_affiliations.size, "affiliation") }
        end
        if @organization.organization_affiliations.any?
          html.div(class: "space-y-3") do
            @organization.organization_affiliations.newest_first.each do |affiliation|
              concat(link_to organization_affiliation_path(affiliation), class: "block rounded-card border border-line bg-surface-2 px-4 py-4 transition hover:border-line-2 hover:bg-surface" do
                html.div(class: "flex items-start justify-between gap-4") do
                  html.div do
                    html.p(class: "text-base font-semibold text-ink") { affiliation.team.name }
                    html.p(class: "mt-1 text-sm text-ink-3") { team_context_label(affiliation.team, style: :full) }
                  end
                  html.div(class: "text-right text-sm text-ink-2") do
                    html.p { affiliation.start_date&.strftime("%Y-%m-%d") || "Unknown start" }
                    html.p { affiliation.end_date&.strftime("%Y-%m-%d") || "Present" }
                  end
                end
              end)
            end
          end
        else
          html.p(class: "text-sm text-ink-3") { "No affiliations recorded for this organization." }
        end
      end
    end
  end
end
