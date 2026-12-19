output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Activation ##{@activation.id}"
  concat activation_show_display(@activation)
end
