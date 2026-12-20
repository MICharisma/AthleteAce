content_for :title, "Sports data"

output_buffer << Admin::CatalogPage.new(@directory).render_in(self) do |page|
  page.heading "Sports data" do
    page.p { "#{pluralize(@counts[:players], "player")} · #{pluralize(@counts[:teams], "team")}" }
  end
  page.render ResultsFrame.new do
    page.tabs
    page.filters admin_catalog_records_path, submit: "Filter sports data", clear: admin_catalog_records_path(kind: @directory.kind) do |filters|
      filters.catalog @leagues, @teams
    end

    page.tools
    page.number_note if @directory.kind == "players"
    page.results @records, @pagy, "record", "Sorted by name · Changes save immediately and appear in correction history." do
      page.export_selection do
        page.render Admin::CatalogTable.new(@records, kind: @directory.kind, edited_ids: @edited_ids, numbers: @number_assignments)
      end
    end
  end
end
