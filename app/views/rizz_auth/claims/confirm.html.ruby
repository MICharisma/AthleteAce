output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "Connect to Rizz", "Check both sides before you connect." do
    html.dl(class: "account-summary") do
      html.dt { "AthleteAce account" }
      html.dd { "#{@ace.handle} · #{masked_email(@ace.email)}".strip.delete_prefix("· ") }
      html.dt { "Requested by Rizz" }
      html.dd { @handoff.speaker_label }
    end
    html.p(class: "account-description") { "Connecting lets #{@handoff.speaker_label} sign you in to this AthleteAce account. You can still sign in here with your own password." }
    concat button_to "Connect this account", rizz_claim_confirm_path, method: :post, class: "game-button", form: { data: { turbo: false } }
    concat button_to "Cancel", rizz_claim_cancel_path, method: :post, class: "game-button"
  end)
end
