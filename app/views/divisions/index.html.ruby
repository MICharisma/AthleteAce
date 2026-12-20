output_buffer << Browse::Listing.new("Divisions").render_in(self) do |list|
  list.division_sort_links
  ratings = Ratings::Summary.new(@divisions, ace: current_ace, catalog: default_spectrums, spectrums: selected_spectrums)
  list.records "divisions", @divisions do |division|
    list.logo_bank_for division
    list.render Ratings::SliderGroup.new(division, selected_spectrums, summary: ratings)
    list.association_links division
    list.quiz_link division, title: "Test your knowledge of teams in this division"
  end
end
