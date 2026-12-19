output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Practices"
  concat(browse_header "Practices" do
    html.span(class: "round-caption") { pluralize @practices.size, "practice" }
  end)
  html.p(class: "round-caption") { "Each connection is one person's own sourced association. A practice named by one person isn't assigned to anyone else's routine." }
  html.section(class: "round-panel") do
    concat(form_with url: practices_path, method: :get, class: "people-filters" do
      html.fieldset(class: "claim-practices") do
        html.legend { "Practices" }
        @practices.each do |practice|
          html.label do
            concat check_box_tag "practice_ids[]", practice.id, @selected_ids.include?(practice.id), id: "practice_filter_#{practice.id}"
            html.whitespace
            concat practice.name
          end
        end
      end
      html.div do
        concat label_tag :protocol_id, "Protocol"
        concat select_tag :protocol_id, options_from_collection_for_select(@protocols, :id, :name, @protocol&.id), include_blank: "Any protocol", class: "account-input"
      end
      html.div do
        concat label_tag :predicate, "Connection"
        concat select_tag :predicate, options_for_select(FigureConnectionsHelper::PRACTICE_PREDICATES.invert, @predicate), include_blank: "Any connection", class: "account-input"
      end
      html.div do
        concat label_tag :period, "When"
        concat select_tag :period, options_for_select(period_options, @period), include_blank: "Any time", class: "account-input"
      end
      html.div(class: "page-actions") do
        concat submit_tag "Show people", name: nil, class: "tool-button"
        if @filtering
          concat link_to "Clear", practices_path, class: "tool-link"
        end
      end
    end)
  end
  if @filtering
    concat render "figure_connections/people", people: @people, claims_by_person: @claims_by_person, card: "practice_card", empty: "No published practice connections match these filters."
  elsif @practices.empty?
    html.section(class: "round-panel") do
      html.p { "No sourced practices have been recorded yet." }
    end
  else
    html.ul(class: "wallet-history") do
      @practices.each do |practice|
        html.li do
          concat link_to practice.name, practice_path(practice)
          html.whitespace
          html.span(class: "round-caption") do
            html.plain "· "
            concat pluralize @people_counts.fetch(practice.id), "person"
          end
        end
      end
    end
  end
end
