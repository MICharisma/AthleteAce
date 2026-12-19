output_buffer << Phlex::HTML.render_in(self) do |html|
  concat google_sign_in_button
end
