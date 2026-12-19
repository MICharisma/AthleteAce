content_for :title, "Claim identities"

output_buffer << Admin::Page.new.render_in(self) do |page|
  page.link_to "Back to claims", admin_figure_claims_path, class: "tool-link"
  page.heading "Businesses, practices, protocols & topics", eyebrow: "Admin · Figure claims" do
    page.p { "Claims point at these records. Same-name records stay separate; give a materially different method its own Protocol." }
  end
  { "business" => "Businesses", "practice" => "Practices", "protocol" => "Protocols", "topic" => "Topics" }.each do |kind, title|
    page.render Admin::ClaimIdentities.new(title, kind, @records[kind])
  end
end
