content_for :title, "Add player"

output_buffer << Admin::CatalogEditor.new("players", @request_key).render_in(self) do |page|
  page.add_player @error
  page.create_player @sports, params do
    page.render Admin::CatalogFields.new(@fields, @values)
  end
end
