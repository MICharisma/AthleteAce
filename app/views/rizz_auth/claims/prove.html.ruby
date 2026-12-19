output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "Connect to Rizz", "#{@handoff.speaker_label} wants to connect to your AthleteAce account. Confirm it's you first." do
    html.p(class: "account-description") { "This browser is signed in as #{@signed_in_ace.handle || masked_email(@signed_in_ace.email)}. Confirm with Google or your password to continue." } if @signed_in_ace
    if google_proof_enabled?
      concat(button_to "/auth/rizz/claim/google", method: :post,
        class: "google-sign-in google-sign-in--prominent",
        form: { class: "google-sign-in-form google-sign-in-form--prominent", data: { turbo: false } } do
        concat image_tag("/google-g.png", alt: "", width: 20, height: 20)
        html.span(class: "google-sign-in-label") { "Confirm with Google" }
        concat image_tag("/google-sign-in-site.svg", alt: "", width: 22, height: 22, class: "google-sign-in-site")
      end)
      html.div(class: "auth-divider") do
        html.span { "or confirm with your password" }
      end
    end
    concat(form_with url: rizz_claim_verify_password_path, class: "account-form" do |form|
      html.div(class: "account-field") do
        concat form.label(:email, "Email")
        concat form.email_field(:email, value: @signed_in_ace&.email, autocomplete: "email", required: true, class: "account-input")
      end
      html.div(class: "account-field") do
        concat form.label(:password, "Password")
        concat form.password_field(:password, autocomplete: "current-password", required: true, class: "account-input")
      end
      concat form.submit "Confirm with password", class: "game-button"
    end)
    html.div(class: "account-links") { button_to "Cancel", rizz_claim_cancel_path, method: :post, class: "tool-button w-full" }
  end)
end
