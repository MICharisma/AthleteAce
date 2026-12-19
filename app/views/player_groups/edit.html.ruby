output_buffer << Phlex::HTML.render_in(self) do |html|
  concat browse_header "Edit #{@player_group.name}"
  concat render "form"
  concat button_to "Delete group", @player_group, method: :delete, class: "tool-button", data: { turbo_confirm: "Delete this group? Saved rounds and adopted quest rosters stay recorded." }
end
