content_for :title, "Add attestation"
kind = params[:kind]

output_buffer << Admin::ClaimPage.new(@claim, kind).render_in(self) do |page|
  page.evidence_heading "Add attestation"
  page.render Admin::AttestationForm.new(kind: kind, claim: @claim, attestation: @attestation, error: @error)
end
