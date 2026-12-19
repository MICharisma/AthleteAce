output_buffer << Accounts::Rizz.new("Connect to Rizz", "Check both sides before you connect.").render_in(self) do |page|
  page.confirm_accounts @ace, @handoff
  page.connect
end
