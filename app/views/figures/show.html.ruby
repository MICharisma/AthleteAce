output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @figure.display_name
  html.section(class: "round-panel") do
    html.h1(class: "page-title") { @figure.display_name }
    @figure.players.includes(:sport).each do |player|
      concat link_to ["Athletic profile", player.sport&.name].compact.join(": "), player_path(player), class: "tool-link"
    end
    concat render "figure_connections/catalog_notice"
  end
  concat render "staff_tenures/list", staff_tenures: @staff_tenures if @staff_tenures.any?
  concat render "figure_connections/sections", business_ties: @business_ties, practice_ties: @practice_ties, statements: @statements
end
