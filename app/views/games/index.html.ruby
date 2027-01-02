content_for :title, "Games"

output_buffer << if @catalog.filtered?
  Games::List.new(@catalog, records: @records, pagy: @pagy, view: @view).render_in(self)
else
  Games::Directory.new(@catalog).render_in(self)
end
