content_for :title, "Edit attestation"
kind = params[:kind]

output_buffer << Admin::ClaimPage.new(@claim, kind).render_in(self) do |page|
  page.evidence_heading "Edit #{@attestation.entity_code}"
  page.render Admin::AttestationForm.new(kind: kind, claim: @claim, attestation: @attestation, error: @error)
end
