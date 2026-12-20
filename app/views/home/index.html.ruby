output_buffer << HomePage.new.render_in(self) do |page|
  page.welcome
  page.catalog
  page.fan_guide
  page.footer_links
end
