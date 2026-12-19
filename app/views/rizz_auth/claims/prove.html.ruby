description = "#{@handoff.speaker_label} wants to connect to your AthleteAce account. Confirm it's you first."

output_buffer << Accounts::Rizz.new("Connect to Rizz", description).render_in(self) do |page|
  page.current_session @signed_in_ace if @signed_in_ace
  page.confirm_with_google if google_proof_enabled?
  page.confirm_with_password @signed_in_ace&.email
  page.cancel "Cancel", rizz_claim_cancel_path
end
