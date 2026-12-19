output_buffer << Phlex::HTML.render_in(self) do |html|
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
end
