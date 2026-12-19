output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @federation.name
  concat(browse_header @federation.name do
    concat link_to "Back to federations", federations_path, class: "tool-button"
  end)
  concat browse_metadata "Abbreviation" => @federation.abbreviation, "Description" => @federation.description, "Url" => external_link_to(@federation.url), "Logo url" => external_link_to(@federation.logo_url)
end
