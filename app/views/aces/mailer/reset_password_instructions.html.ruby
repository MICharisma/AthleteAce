output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p do
    html.plain "Hello "
    concat @resource.email
    html.plain "!"
  end
  html.p { "Someone has requested a link to change your password. You can do this through the link below." }
  html.p { link_to 'Change my password', edit_password_url(@resource, reset_password_token: @token) }
  html.p { "If you didn't request this, please ignore this email." }
  html.p { "Your password won't change until you access the link above and create a new one." }
end
