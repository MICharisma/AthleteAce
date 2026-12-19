output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p do
    html.plain "Hello "
    concat @resource.email
    html.plain "!"
  end
  html.p { "Your account has been locked due to an excessive number of unsuccessful sign in attempts." }
  html.p { "Click the link below to unlock your account:" }
  html.p { link_to 'Unlock my account', unlock_url(@resource, unlock_token: @token) }
end
