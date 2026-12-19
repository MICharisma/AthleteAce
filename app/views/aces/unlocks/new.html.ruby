output_buffer << Phlex::HTML.render_in(self) do |html|
  html.h2 { "Resend unlock instructions" }
  concat(form_for(resource, as: resource_name, url: unlock_path(resource_name), html: { method: :post }) do |f|
    concat render "aces/shared/error_messages", resource: resource
    html.div(class: "field") do
      concat f.label :email
      html.br
      concat f.email_field :email, autofocus: true, autocomplete: "email"
    end
    html.div(class: "actions") { f.submit "Resend unlock instructions" }
  end)
  concat render "aces/shared/links"
end
