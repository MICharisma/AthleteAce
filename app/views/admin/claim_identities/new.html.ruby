output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Add #{params[:kind]}"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back", admin_claim_identities_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Figure claims" }
        html.h1(class: "page-title") do
          html.plain "Add "
          concat params[:kind]
        end
      end
    end
    if @error
      html.div(role: "alert", class: "round-panel") do
        html.p { @error }
      end
    end
    html.section(class: "round-panel") do
      concat(form_with scope: :record, url: admin_create_claim_identity_path(params[:kind]), class: "people-actions catalog-form" do |form|
        concat claim_text_field form, :name, @record.name, required: true
        concat claim_text_field form, :entity_code, nil, label: "Entity code", hint: "Leave blank to build one from the name."
        Admin::ClaimIdentitiesController::FIELDS.fetch(params[:kind]).without("name").each do |field|
          if %w[description routine].include?(field)
            concat claim_text_area form, field, @record.public_send(field), hint: field == "routine" ? "The concrete method the source describes, without assigning it a purpose." : nil
          else
            concat claim_text_field form, field, @record.public_send(field)
          end
        end
        html.div(class: "page-actions") { form.submit "Add #{params[:kind]}", class: "tool-button" }
      end)
    end
  end
end
