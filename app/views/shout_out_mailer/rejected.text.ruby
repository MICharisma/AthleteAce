message = "Your shout-out for #{@shout_out.target_name} was declined during review and will not appear on Feed."
message << "\n\nReviewer note: #{@reason}" if @reason
message << "\n\nYour full #{@bid} bid was returned to your AthleteAce credit wallet." if @paid
message << "\n\nView your shout-out: #{shout_out_url(@shout_out)}"
message << "\nCredit wallet: #{wallet_url}" if @paid
output_buffer.safe_concat "#{message}\n"
