content_for :title, "Edit #{@claim.entity_code}"

output_buffer << Admin::ClaimPage.new(@claim, params[:kind]).render_in(self) do |page|
  page.edit_heading
  concat render "form"
end
