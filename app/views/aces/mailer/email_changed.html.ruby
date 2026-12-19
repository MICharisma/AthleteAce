output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p do
    html.plain "Hello "
    concat @email
    html.plain "!"
  end
  if @resource.try(:unconfirmed_email?)
    html.p do
      html.plain "We're contacting you to notify you that your email is being changed to "
      concat @resource.unconfirmed_email
      html.plain "."
    end
  else
    html.p do
      html.plain "We're contacting you to notify you that your email has been changed to "
      concat @resource.email
      html.plain "."
    end
  end
end
