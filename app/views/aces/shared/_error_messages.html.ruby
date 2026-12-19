output_buffer << Phlex::HTML.render_in(self) do |html|
  if resource.errors.any?
    html.div(id: "error_explanation", class: "account-errors", role: "alert", data: { turbo_cache: "false" }) do
      html.h2 { I18n.t("errors.messages.not_saved", count: resource.errors.count, resource: resource.class.model_name.human.downcase) }
      html.ul do
        resource.errors.full_messages.each do |message|
          html.li { message }
        end
      end
    end
  end
end
