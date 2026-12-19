output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Divisions"
  concat browse_header "Divisions"
  concat division_sort_links
  html.div(id: "divisions") do
    @divisions.each do |division|
      html.div(id: dom_id(division), class: "index-record") do
        concat logo_bank_for division
        concat rating_slider_container division, selected_spectrums
        concat association_links division
        concat quiz_link division, title: "Test your knowledge of teams in this division"
      end
    end
  end
  concat browse_empty @divisions, "Divisions"
end
