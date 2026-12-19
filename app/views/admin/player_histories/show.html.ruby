output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "#{@player.name} · Player history"
  html.div(class: "moderation-page people-page") do
    html.div(class: "page-actions") do
      concat link_to "Back to players", admin_catalog_records_path(kind: "players"), class: "tool-link"
      concat link_to "Edit profile data", edit_admin_catalog_record_path(@player, kind: "players"), class: "tool-link"
      concat link_to "Public player page", player_path(@player, side: "admin"), class: "tool-link"
    end
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data · Player history" }
        html.h1(class: "page-title") { @player.name }
        html.p { @player.entity_code.presence || "No entity code" }
        html.p do
          html.plain "Current profile team: "
          concat @player.team&.name || "Unassigned"
        end
      end
    end
    html.p(class: "round-caption") { "Contracts, team assignments, roster observations, transactions, and actual appearances are separate recorded facts. Missing records do not establish absence or eligibility. Unknown dates remain unknown." }
    html.nav(class: "page-actions", "aria-label": "Player history") do
      @counts.each do |tab, count|
        concat link_to "#{tab == :numbers ? "Number assignments" : tab.to_s.humanize} (#{count})", admin_player_history_path(@player, tab: tab), class: "tool-button", aria: { current: @tab == tab.to_s ? "page" : nil }
      end
    end
    html.p(class: "round-caption") do
      concat pluralize @pagy.count, "record"
      html.plain " · Newest known dates first · Up to 25 per page"
    end
    concat render @tab
    if @records.empty?
      html.section(class: "round-panel") do
        html.h2 do
          html.plain "No recorded "
          concat @tab == "numbers" ? "number assignments" : @tab
          html.plain "."
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
