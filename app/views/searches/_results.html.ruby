output_buffer << Phlex::HTML.render_in(self) do |html|
  settings = shell_search_settings(@search.query)
  if @search.query.length < 2
    html.p(class: "search-empty") { "Enter at least 2 characters." }
  elsif @groups.empty? && settings.empty?
    html.p(class: "search-empty") do
      html.plain "No results for \""
      concat @search.query
      html.plain "\"."
    end
  end
  @groups.each do |name, records|
    html.section(class: "search-group", role: "group", "aria-label": name.to_s) do
      html.h3 { name }
      records.each do |record|
        concat(link_to shell_search_path(record), class: "search-result entity-chip", role: "option", aria: { selected: false },
          id: "search-#{record.model_name.singular}-#{record.id}", data: { search_target: "result", action: "click->search#choose", entity: record.model_name.singular } do
          concat icon_for_resource record.model_name.singular, size: 18
          html.span do
            concat shell_search_name record
            html.small { shell_search_subtitle record, query: @search.query, teams: @groups["Teams"] }
          end
        end)
      end
    end
  end
  if settings.any?
    html.section(class: "search-group", role: "group", "aria-label": "Settings") do
      html.h3 { "Settings" }
      settings.each_with_index do |(name, path), index|
        concat link_to name, path, class: "search-result", role: "option", aria: { selected: false }, id: "search-setting-#{index}", data: { search_target: "result", action: "click->search#choose" }
      end
    end
  end
end
