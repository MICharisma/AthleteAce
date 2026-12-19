output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card t(".title"), t(".description") do
    if @signed_in_ace
      html.p(class: "account-description", role: "status") { t(".signed_in_notice", account: @signed_in_ace.handle || RizzSignIn.mask_email(@signed_in_ace.email)) }
    end
    if google_proof_enabled?
      html.div(class: "google-link-callout") do
        if @handoff.google_uid.present?
          html.p(class: "account-hint", role: "status") { t(".google_linked") }
        else
          html.p(class: "google-link-callout-title") { t(".google_summary") }
          html.p(class: "account-hint") { t(".google_hint", email: RizzSignIn.mask_email(@handoff.email)) }
          concat(button_to "/auth/rizz/claim/google", method: :post,
            class: "google-sign-in google-sign-in--prominent",
            form: { class: "google-sign-in-form google-sign-in-form--prominent", data: { turbo: false } } do
            concat image_tag("/google-g.png", alt: "", width: 20, height: 20)
            html.span(class: "google-sign-in-label") { t(".google_button") }
            concat image_tag("/google-sign-in-site.svg", alt: "", width: 22, height: 22, class: "google-sign-in-site")
          end)
        end
      end
    end
    concat(form_with model: @ace, scope: :ace, url: rizz_create_path, class: "account-form", data: { turbo: false, controller: "single-submit", action: "submit->single-submit#submit pageshow@window->single-submit#reset" } do |form|
      concat render "aces/shared/error_messages", resource: @ace
      concat account_field form, :email, type: :email, value: @handoff.email, readonly: true, hint: t(".email_hint")
      concat account_field form, :username, type: :text, label: t(".handle"), autocomplete: "username", required: true, minlength: 3, maxlength: 24, pattern: "[A-Za-z0-9_]{3,24}", hint: t(".handle_hint")
      if @suggested_username_taken
        html.p(class: "account-hint", role: "status") { t(".handle_taken", handle: @ace.username) }
      end
      concat account_field form, :display_name, type: :text, label: t(".display_name"), autocomplete: "nickname", required: true, maxlength: 60
      html.details(class: "account-field", open: @ace.errors[:password].any? || @ace.errors[:password_confirmation].any?) do
        html.summary { t(".password_summary") }
        concat account_field form, :password, type: :password, autocomplete: "new-password", required: false, hint: t(".password_hint", minimum: minimum_password_length)
        concat account_field form, :password_confirmation, type: :password, label: t(".password_confirmation"), autocomplete: "new-password", required: false
      end
      concat form.submit t(".submit"), class: "game-button", data: { single_submit_target: "button" }
    end)
    html.div(class: "account-links") { button_to t(".cancel"), rizz_create_cancel_path, method: :post, class: "tool-button w-full" }
  end)
end
