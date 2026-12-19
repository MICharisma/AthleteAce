# frozen_string_literal: true

class Accounts::RizzSignup < Accounts::Rizz
  register_value_helper :minimum_password_length

  def signed_in_notice(ace)
    p(class: "account-description", role: "status") { copy(:signed_in_notice, account: account_name(ace)) }
  end

  def link_google(handoff)
    div(class: "google-link-callout") do
      if handoff.google_uid.present?
        p(class: "account-hint", role: "status") { copy(:google_linked) }
      else
        p(class: "google-link-callout-title") { copy(:google_summary) }
        p(class: "account-hint") { copy(:google_hint, email: RizzSignIn.mask_email(handoff.email)) }
        google_button copy(:google_button)
      end
    end
  end

  def registration(ace, email:, handle_taken:)
    data = { turbo: false, controller: "single-submit", action: "submit->single-submit#submit pageshow@window->single-submit#reset" }
    form_with model: ace, scope: :ace, url: rizz_create_path, class: "account-form", data: data do |form|
      errors_for ace
      field form, :email, type: :email, value: email, readonly: true, hint: copy(:email_hint)
      handle_field form, autofocus: false, label: copy(:handle), hint: copy(:handle_hint)
      p(class: "account-hint", role: "status") { copy(:handle_taken, handle: ace.username) } if handle_taken
      display_name_field form, label: copy(:display_name)
      optional_password form, ace
      form.submit copy(:submit), class: "game-button", data: { single_submit_target: "button" }
    end
  end

  private

  def optional_password(form, ace)
    details(class: "account-field", open: ace.errors[:password].any? || ace.errors[:password_confirmation].any?) do
      summary { copy(:password_summary) }
      new_password_fields form, required: false, confirmation: copy(:password_confirmation),
        hint: copy(:password_hint, minimum: minimum_password_length)
    end
  end

  def copy(key, **options)
    t("rizz_auth.creations.new.#{key}", **options)
  end
end
