kind = params[:kind]
content_for :title, "New #{kind} claim"

output_buffer << Admin::Page.new.render_in(self) do |page|
  page.link_to "Back to claims", admin_figure_claims_path, class: "tool-link"
  page.heading "New #{Admin::ClaimsDirectory::KINDS.fetch(kind)}", eyebrow: "Admin · Figure claims" do
    page.p { "New claims start pending. Add evidence, then publish." }
  end
  concat render "form"
end
