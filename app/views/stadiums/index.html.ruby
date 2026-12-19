output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Stadia"
  concat browse_header "Stadia"
  html.div(id: "stadiums") do
    @stadiums.each do |stadium|
      html.div(id: dom_id(stadium), class: "index-record") do
        concat display_name_with_lazy_logo(stadium)
        concat link_to_name stadium.city
        concat display_name_with_lazy_logo stadium.state, logo_attribute: :flag_url
        concat display_name_with_lazy_logo stadium.country, logo_attribute: :flag_url
        concat association_links(stadium)
      end
    end
  end
  concat browse_empty @stadiums, "Stadia"
end
