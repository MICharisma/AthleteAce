output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p do
    html.plain "Hello "
    concat @resource.email
    html.plain "!"
  end
  html.p { "We're contacting you to notify you that your password has been changed." }
end
