output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Edit #{@record.name}"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to #{@kind}", admin_catalog_records_path(kind: @kind), class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data" }
        html.h1(class: "page-title") do
          html.plain "Edit "
          concat @record.name
        end
        html.p do
          concat @record.entity_code.presence || "No entity code"
          html.plain " · "
          concat @record.league&.name || "League unknown"
        end
      end
    end
    if @kind == "players"
      concat link_to "Player history", admin_player_history_path(@record), class: "tool-button"
    end
    if @error
      html.div(role: "alert", class: "round-panel") do
        html.p { @error }
        concat link_to "Reload current record", edit_admin_catalog_record_path(@record, kind: @kind), class: "tool-link"
      end
    end
    html.section(class: "round-panel") do
      concat(form_with url: admin_catalog_record_path(@record, kind: @kind), method: :patch, class: "people-actions catalog-form" do |form|
        concat form.hidden_field :version, value: @version
        concat form.hidden_field :request_key, value: @request_key
        concat render "fields"
        html.p(class: "round-caption") { "Save first, then add a reason to the recorded change. Corrections need to be copied into seed sources before a rebuild." }
        html.div(class: "page-actions") do
          concat form.submit "Save changes", class: "tool-button"
          concat link_to "Cancel", admin_catalog_records_path(kind: @kind), class: "tool-link"
        end
      end)
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Recent corrections" }
      if @history.empty?
        html.p { "No recorded edits." }
      end
      html.ul(class: "wallet-history") do
        @history.each do |edit|
          html.li do
            concat link_to "Edit ##{edit.id}", admin_catalog_edit_path(edit)
            html.plain " · "
            concat edit.actor_name
            html.plain " · "
            concat l edit.created_at, format: :long
            html.p { edit.reason.presence || "Reason not supplied" }
          end
        end
      end
      concat link_to "All correction history", admin_catalog_edits_path, class: "tool-link"
    end
  end
end
