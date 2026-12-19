output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Catalog edit ##{@edit.id}"
  html.div(class: "moderation-page people-page") do
    concat link_to "Correction history", admin_catalog_edits_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") do
          html.plain "Admin · Sports data · Edit #"
          concat @edit.id
        end
        html.h1(class: "page-title") { @edit.record_name }
        html.p do
          concat @edit.actor_name
          html.plain " · "
          concat l @edit.created_at, format: :long
        end
        html.p(class: "round-caption") do
          concat @edit.record_type
          html.plain " · "
          concat @edit.entity_code.presence || "No entity code"
          html.plain " · Record #"
          concat @edit.record_id
        end
      end
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Saved changes" }
      if @edit.before_values.empty?
        html.p do
          html.plain "Created a new "
          concat @edit.record_type.downcase
          html.plain ". There was no previous record."
        end
      end
      @edit.after_values.each do |field, value|
        html.div(class: "catalog-change") do
          html.h3 { field.humanize }
          html.dl(class: "catalog-diff") do
            html.div do
              html.dt { "Before" }
              html.dd { catalog_value @edit.before_values[field] }
            end
            html.div do
              html.dt { "After" }
              html.dd { catalog_value value }
            end
          end
        end
      end
    end
    if @error
      html.p(role: "alert") { @error }
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Reason" }
      if @edit.reason.present?
        html.p(class: "catalog-reason") { @edit.reason }
        html.p(class: "round-caption") do
          html.plain "Supplied "
          concat l @edit.reason_supplied_at, format: :long
          html.plain ". This explanation belongs to edit #"
          concat @edit.id
          html.plain "."
        end
      else
        html.p { "Reason not supplied" }
        if @edit.actor_id == current_ace.id
          concat(form_with url: admin_catalog_edit_path(@edit), method: :patch, class: "people-actions" do |form|
            html.div do
              concat form.label :reason, "Why did you make this change?"
              concat form.text_area :reason, value: params[:reason].is_a?(String) ? params[:reason] : nil, required: true, maxlength: 2000, rows: 4, class: "moderation-reason"
            end
            html.p(class: "round-caption") { "Your change is already saved. Add a reason now or return to this edit later. The submitted reason stays with this edit." }
            html.div(class: "page-actions") do
              concat form.submit "Save reason", class: "tool-button"
              concat link_to "Skip for now", admin_catalog_records_path(kind: catalog_kind(@edit)), class: "tool-link"
            end
          end)
        else
          html.p(class: "round-caption") { "The admin who made this edit can add the reason." }
        end
      end
    end
    concat link_to "Back to sports data", admin_catalog_records_path(kind: catalog_kind(@edit)), class: "tool-link"
  end
end
