class Searches::Results < ApplicationComponent
  register_value_helper :shell_search_settings
  register_value_helper :shell_search_path
  register_value_helper :shell_search_name
  register_value_helper :shell_search_subtitle
  register_output_helper :icon_for_resource

  def initialize(search)
    @query = search.query
    @groups = search.groups
  end

  def view_template
    settings = shell_search_settings(@query)
    if @query.length < ShellSearch::MIN_LENGTH
      p(class: "search-empty") { t("shell.search_prompt") }
    elsif @groups.empty? && settings.empty?
      p(class: "search-empty") { %(No results for "#{@query}".) }
    end

    @groups.each do |name, records|
      group(name) { records.each { |record| record_link(record) } }
    end
    group("Settings") { settings_links(settings) } if settings.any?
  end

  private

  def group(name)
    section(class: "search-group", role: "group", aria: { label: name.to_s }) do
      h3 { name }
      yield
    end
  end

  def record_link(record)
    entity = record.model_name.singular
    link_to shell_search_path(record), class: "search-result entity-chip", role: "option", aria: { selected: false },
      id: "search-#{entity}-#{record.id}", data: { search_target: "result", action: "click->search#choose", entity: entity } do
      icon_for_resource entity, size: 18
      span do
        plain shell_search_name(record)
        small { shell_search_subtitle record, query: @query, teams: @groups["Teams"] }
      end
    end
  end

  def settings_links(settings)
    settings.each_with_index do |(name, path), index|
      link_to name, path, class: "search-result", role: "option", aria: { selected: false }, id: "search-setting-#{index}",
        data: { search_target: "result", action: "click->search#choose" }
    end
  end
end
