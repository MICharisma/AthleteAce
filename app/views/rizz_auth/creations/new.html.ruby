output_buffer << Accounts::RizzSignup.new(t(".title"), t(".description")).render_in(self) do |page|
  page.signed_in_notice @signed_in_ace if @signed_in_ace
  page.link_google @handoff if google_proof_enabled?
  page.registration @ace, email: @handoff.email, handle_taken: @suggested_username_taken
  page.cancel t(".cancel"), rizz_create_cancel_path
end
