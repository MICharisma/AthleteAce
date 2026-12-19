output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Year #{@year.number}"
  concat(browse_header "Year #{@year.number}" do
    concat link_to "Back to Years", years_path, class: "tool-button"
  end)
  concat browse_metadata "Year Number" => @year.number, "Created" => "#{time_ago_in_words(@year.created_at)} ago", "Seed Version" => @year.seed_version, "Last Seeded" => (@year.last_seeded_at && "#{time_ago_in_words(@year.last_seeded_at)} ago")
  concat render_collection @year.seasons.includes(:league)
end
