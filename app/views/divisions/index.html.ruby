output_buffer << Browse::Listing.new("Divisions").render_in(self) do |list|
  list.division_sort_links
  list.records "divisions", @divisions do |division|
    list.logo_bank_for division
    list.render Ratings::SliderGroup.new(division, selected_spectrums)
    list.association_links division
    list.quiz_link division, title: "Test your knowledge of teams in this division"
  end
end
