output_buffer << Browse::Listing.new("States").render_in(self) do |list|
  list.records "states", @states do |state|
    list.flag state
    list.association_links state
    list.flag state.country
    list.team_quiz state
  end
end
