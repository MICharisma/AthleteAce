output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p do
    html.plain "Welcome "
    concat @email
    html.plain "!"
  end
  html.p { "You can confirm your account email through the link below:" }
  html.p { link_to 'Confirm my account', confirmation_url(@resource, confirmation_token: @token) }
end
