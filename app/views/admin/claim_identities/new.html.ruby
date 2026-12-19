title = "Add #{params[:kind]}"
content_for :title, title

output_buffer << Admin::Page.new.render_in(self) do |page|
  page.link_to "Back", admin_claim_identities_path, class: "tool-link"
  page.heading title, eyebrow: "Admin · Figure claims"
  page.render Admin::ClaimIdentityForm.new(kind: params[:kind], record: @record, error: @error)
end
