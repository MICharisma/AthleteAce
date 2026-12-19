content_for :title, "Figure claims"

output_buffer << Admin::ClaimsDirectory.new.render_in(self) do |page|
  page.overview @status
  page.filters @status, @kind, @counts
  page.results @claims
end
