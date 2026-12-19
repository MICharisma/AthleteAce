output_buffer << Phlex::HTML.render_in(self) do |html|
  concat browse_header "New player group"
  concat render "form"
end
