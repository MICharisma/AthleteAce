output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Contract ##{@contract.id}"
  concat contract_show_display(@contract)
end
