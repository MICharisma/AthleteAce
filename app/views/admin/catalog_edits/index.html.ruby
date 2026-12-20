content_for :title, "Correction history"

output_buffer << Admin::CorrectionsPage.new.render_in(self) do |page|
  page.render ResultsFrame.new do
    page.history @pagy.count, pending: @pending
    page.edits @edits, @pagy
  end
end
