content_for :title, "Content catalog"

output_buffer << Admin::ContentPage.new(@directory).render_in(self) do |page|
  page.overview
  page.totals @counts
  page.render ResultsFrame.new do
    page.filters admin_content_catalog_path, submit: "Filter content" do |filters|
      filters.content @creators
    end
    page.new_records
    page.content @records, @pagy, @escalations
  end
end
