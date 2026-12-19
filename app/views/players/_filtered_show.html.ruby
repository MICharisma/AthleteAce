output_buffer << Phlex::HTML.render_in(self) do |html|
  concat player_breadcrumbs @player, @filtered_breadcrumb, @current_filters
end
