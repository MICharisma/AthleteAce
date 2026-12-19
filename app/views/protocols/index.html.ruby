output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Protocols"
  concat(browse_header "Protocols" do
    html.span(class: "round-caption") { pluralize @pagy.count, "protocol" }
  end)
  html.p(class: "round-caption") { "Concrete methods and routines. What each one means is attributed to each person's own source." }
  if @protocols.empty?
    html.section(class: "round-panel") do
      html.p { "No sourced protocols have been recorded yet." }
    end
  else
    html.ul(class: "wallet-history") do
      @protocols.each do |protocol|
        html.li do
          concat link_to protocol.name, protocol_path(protocol)
          html.whitespace
          html.span(class: "round-caption") do
            html.plain "· "
            concat pluralize @people_counts.fetch(protocol.id), "person"
          end
          if protocol.routine
            html.p(class: "round-caption") { protocol.routine }
          end
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
