content_for :title, "Protocols"

output_buffer << FigureConnections::Directory.new(@people_counts).render_in(self) do |directory|
  directory.heading "Protocols", @pagy.count, "protocol"
  directory.introduction "Concrete methods and routines. What each one means is attributed to each person's own source."
  directory.entries @protocols, empty: "No sourced protocols have been recorded yet.", pagy: @pagy do |protocol|
    directory.entry protocol, protocol_path(protocol)
    directory.introduction protocol.routine if protocol.routine
  end
end
