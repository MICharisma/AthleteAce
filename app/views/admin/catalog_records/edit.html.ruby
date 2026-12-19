content_for :title, "Edit #{@record.name}"

output_buffer << Admin::CatalogEditor.new(@kind, @request_key).render_in(self) do |page|
  page.edit_record @record, @error
  page.save_changes @record, @version do
    page.render Admin::CatalogFields.new(@fields, @values)
  end
  page.recent_corrections @history
end
