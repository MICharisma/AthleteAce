# frozen_string_literal: true

class Accounts::Rizz < Accounts::Page
  include Phlex::Rails::Helpers::FormWith
  include Phlex::Rails::Helpers::ImageTag

  def confirm_accounts(ace, handoff)
    dl(class: "account-summary") do
      dt { "AthleteAce account" }
      dd { [ ace.handle, RizzSignIn.mask_email(ace.email) ].compact.join(" · ") }
      dt { "Requested by Rizz" }
      dd { handoff.speaker_label }
    end
    p(class: "account-description") do
      "Connecting lets #{handoff.speaker_label} sign you in to this AthleteAce account. You can still sign in here with your own password."
    end
  end

  def connect
    button_to "Connect this account", rizz_claim_confirm_path, method: :post, class: "game-button", form: { data: { turbo: false } }
    button_to "Cancel", rizz_claim_cancel_path, method: :post, class: "game-button"
  end

  def current_session(ace)
    p(class: "account-description") do
      "This browser is signed in as #{account_name ace}. Confirm with Google or your password to continue."
    end
  end

  def confirm_with_google
    google_button "Confirm with Google"
    div(class: "auth-divider") { span { "or confirm with your password" } }
  end

  def confirm_with_password(email)
    form_with url: rizz_claim_verify_password_path, class: "account-form" do |form|
      email_field form, label: "Email", value: email
      field form, :password, type: :password, label: "Password", autocomplete: "current-password", required: true
      form.submit "Confirm with password", class: "game-button"
    end
  end

  def cancel(label, path)
    div(class: "account-links") { button_to label, path, method: :post, class: "tool-button w-full" }
  end

  private

  def account_name(ace)
    ace.handle || RizzSignIn.mask_email(ace.email)
  end

  def google_button(label)
    button_to "/auth/rizz/claim/google", method: :post, class: "google-sign-in google-sign-in--prominent",
      form: { class: "google-sign-in-form google-sign-in-form--prominent", data: { turbo: false } } do
      image_tag "/google-g.png", alt: "", width: 20, height: 20
      span(class: "google-sign-in-label") { label }
      image_tag "/google-sign-in-site.svg", alt: "", width: 22, height: 22, class: "google-sign-in-site"
    end
  end
end
