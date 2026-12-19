output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Countries"
  concat browse_header "Countries"
  html.div(id: "countries") do
    @countries.each do |country|
      html.div(id: dom_id(country), class: "index-record") do
        concat display_name_with_lazy_logo country, logo_attribute: :flag_url
        concat association_links country
      end
    end
  end
  concat browse_empty @countries, "Countries"
end
