output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Content catalog"
  html.div(class: "content-catalog people-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin" }
        html.h1(class: "page-title") { "Content catalog" }
        html.p(class: "round-caption") { "Manage quests, achievements, and rating spectrums." }
      end
      html.div(class: "page-actions") do
        concat link_to "Review queue", moderation_path, class: "tool-button"
        concat link_to "Decision log", moderation_log_path, class: "tool-button"
        concat link_to "Moderation oversight", admin_moderation_oversight_path, class: "tool-button"
      end
    end
    html.section(class: "content-catalog-totals", "aria-label": "All content totals") do
      @counts.each do |type, count|
        html.div(class: "round-panel") do
          html.p(class: "eyebrow") { type.pluralize }
          html.strong { number_with_delimiter count }
          html.p(class: "round-caption") { "All statuses" }
        end
      end
    end
    concat(form_with url: admin_content_catalog_path, method: :get, class: "people-filters" do |form|
      html.div do
        concat form.label :q, "Search content"
        concat form.search_field :q, value: @directory.query, maxlength: 80, placeholder: "Name or description", class: "account-input"
      end
      html.div do
        concat form.label :item_type, "Content type"
        concat form.select :item_type, options_for_select(Admin::ContentDirectory::TYPES.keys.map { |type| [type.pluralize, type] }, @directory.type), { include_blank: "All content" }, class: "account-input"
      end
      html.div do
        concat form.label :status, "Status"
        concat form.select :status, options_for_select(MixingBoard::Queue::STATUSES.map { |status| [status.titleize, status] }, @directory.status), { include_blank: "All statuses" }, class: "account-input"
      end
      html.div do
        concat form.label :creator_id, "Creator"
        concat form.select :creator_id, options_for_select([["System or deleted account", "unattributed"]] + @creators.map { |ace| ["#{ace.public_name} · #{ace.handle}", ace.id.to_s] }, @directory.creator_id), { include_blank: "All creators" }, class: "account-input"
      end
      html.div do
        concat form.label :sort, "Sort"
        concat form.select :sort, options_for_select(Admin::ContentDirectory::SORTS.invert, @directory.sort), {}, class: "account-input"
      end
      html.div(class: "page-actions") do
        concat form.submit "Filter content", class: "tool-button"
        concat link_to "Clear", admin_content_catalog_path, class: "tool-link"
      end
    end)
    html.div(class: "page-actions") do
      concat link_to "New quest", new_quest_path(side: "admin"), class: "tool-button"
      concat link_to "New achievement", new_achievement_path(side: "admin"), class: "tool-button"
      concat link_to "New Spectrum", new_spectrum_path(side: "admin"), class: "tool-button"
    end
    html.p(class: "round-caption content-catalog-result-count") do
      concat pluralize @pagy.count, "matching record"
      html.plain " · "
      concat Admin::ContentDirectory::SORTS.fetch(@directory.sort)
    end
    if @records.empty?
      html.section(class: "round-panel") do
        html.h2(class: "profile-section-title") { "No matching content" }
        html.p { "Try another name or change the filters." }
      end
    else
      html.div(class: "data-table data-table--responsive") do
        html.table do
          html.thead do
            html.tr do
              html.th(scope: "col") { "Content" }
              html.th(scope: "col") { "Status" }
              html.th(scope: "col") { "Creator" }
              html.th(scope: "col") { "Updated" }
              html.th(scope: "col") { "Actions" }
            end
          end
          html.tbody do
            @records.each do |record|
              html.tr(id: "content_#{dom_id(record)}") do
                html.td("data-label": "Content") do
                  html.div do
                    html.p(class: "eyebrow") do
                      concat icon_for_resource record.model_name.singular, size: 16
                      html.whitespace
                      concat record.model_name.human
                    end
                    concat link_to record.name, polymorphic_path(record, side: "admin"), class: "content-catalog-name"
                    if record.description.present?
                      html.p(class: "round-caption") { truncate record.description, length: 160 }
                    end
                    if record.is_a?(Spectrum)
                      html.p(class: "round-caption") do
                        concat record.low_label
                        html.plain " to "
                        concat record.high_label
                      end
                    elsif record.is_a?(Achievement)
                      concat entity_link record.target
                    end
                  end
                end
                html.td("data-label": "Status") do
                  html.div do
                    concat status_badge record.moderation_status
                    html.p(class: "round-caption") do
                      html.plain "Revision "
                      concat record.moderation_revision
                    end
                    if (escalation = @escalations[[record.class.name, record.id]])
                      concat link_to "Open escalation", escalation_path(escalation), class: "tool-link"
                    end
                  end
                end
                html.td("data-label": "Creator") do
                  html.div do
                    if record.created_by
                      concat link_to record.created_by.public_name, admin_person_path(record.created_by)
                      html.p(class: "round-caption") { record.created_by.handle }
                    else
                      html.span(class: "round-caption") { "System or deleted account" }
                    end
                  end
                end
                html.td("data-label": "Updated") do
                  html.div do
                    html.time(datetime: record.updated_at.utc.iso8601.to_s) { record.updated_at.utc.strftime("%b %-d, %Y") }
                    html.p(class: "round-caption") { record.updated_at.utc.strftime("%H:%M UTC") }
                  end
                end
                html.td("data-label": "Actions") do
                  html.div(class: "page-actions") do
                    concat link_to "Edit", edit_polymorphic_path(record, side: "admin"), class: "tool-button", aria: { label: "Edit #{record.name}" }
                    concat link_to "Review & history", moderation_item_path(type: record.class.name, id: record.id, queue_status: record.moderation_status, item_type: record.class.name), class: "tool-button", aria: { label: "Review and history for #{record.name}" }
                  end
                end
              end
            end
          end
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
