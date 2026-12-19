content_for :title, "Practices"

output_buffer << FigureConnections::Directory.new(@people_counts).render_in(self) do |directory|
  directory.heading "Practices", @practices.size, "practice"
  directory.introduction "Each connection is one person's own sourced association. A practice named by one person isn't assigned to anyone else's routine."
  concat render "filters"

  if @filtering
    concat render "figure_connections/people", people: @people, claims_by_person: @claims_by_person, card: "practice_card", empty: "No published practice connections match these filters."
  else
    directory.entries @practices, empty: "No sourced practices have been recorded yet." do |practice|
      directory.entry practice, practice_path(practice)
    end
  end
end
