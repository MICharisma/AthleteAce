output_buffer << Admin::ShotLibrary.new(@shot).render_in(self) do |library|
  library.toolbar t(".title"), t(".library"), admin_shots_path
  library.preview
  library.edit_tags
  library.tagged_players @captures
  library.player_search @query, @players
end
