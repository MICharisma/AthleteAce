content_for :title, "Catalog edit ##{@edit.id}"

output_buffer << Admin::CorrectionsPage.new.render_in(self) do |page|
  page.record @edit
  page.changes @edit
  page.p(role: "alert") { @error } if @error
  page.explanation @edit, author: @edit.actor_id == current_ace.id, reason: params[:reason]
  page.link_to "Back to sports data", admin_catalog_records_path(kind: catalog_kind(@edit)), class: "tool-link"
end
