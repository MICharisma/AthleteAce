output_buffer << ApplicationLayout.new(current_theme, home: !current_ace && current_page?(main_app.root_path), full_bleed: content_for?(:full_bleed)).render_in(self) do |layout|
  layout.head do
    layout.metadata analytics_context
    concat yield :head
    layout.assets
    layout.analytics_script
  end

  layout.shell current_side do
    if (lab = lab_database_context)
      layout.lab_banner lab
    end
    layout.navigation
    layout.content do
      concat render_floating_spectrum_picker if content_for?(:rating_sliders)
      layout.message :notice, notice if notice
      layout.message :alert, alert if alert
      concat render "posting_statuses/banner" if current_ace && !content_for?(:posting_status)
      concat yield
    end
  end
end
