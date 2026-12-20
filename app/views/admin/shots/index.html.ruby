output_buffer << Admin::ShotLibrary.new(@shot).render_in(self) do |library|
  library.toolbar t(".title"), t(".sports_data"), admin_catalog_records_path
  library.upload
  library.render ResultsFrame.new do
    library.filters @tag, unassigned: params[:unassigned] == "1"
    library.gallery @shots, @pagy
  end
end
