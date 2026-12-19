output_buffer << Phlex::HTML.render_in(self) do |html|
  html.plain "      "
  @fields.each do |field|
    value = @values[field]
    html.div do
      concat label_tag "record_#{field}", field.humanize
      if Admin::EditCatalog::ARRAYS.include?(field)
        concat text_area_tag "record[#{field}]", value.is_a?(Array) ? value.join("\n") : value, id: "record_#{field}", rows: field == "bio" ? 5 : 3, class: "moderation-reason"
        html.p(class: "round-caption") do
          html.plain "One "
          concat field == "bio" ? "paragraph" : field == "photo_urls" ? "URL" : "nickname"
          html.plain " per line."
        end
      elsif field == "active"
        concat select_tag "record[active]", options_for_select([["Unknown", "unknown"], ["Active", "true"], ["Inactive", "false"]], value.nil? ? "unknown" : value.to_s), id: "record_active", class: "account-input"
      elsif field == "birthdate"
        concat date_field_tag "record[#{field}]", value, id: "record_#{field}", class: "account-input"
      elsif Admin::EditCatalog::YEARS.include?(field)
        concat number_field_tag "record[#{field}]", value, id: "record_#{field}", min: 1000, max: 9999, step: 1, class: "account-input"
      else
        concat text_field_tag "record[#{field}]", value, id: "record_#{field}", maxlength: field.end_with?("url") ? 2048 : field == "abbreviation" ? 16 : 100, class: "account-input"
      end
    end
  end
end
