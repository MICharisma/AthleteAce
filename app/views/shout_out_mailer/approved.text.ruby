message = "Your shout-out for #{@shout_out.target_name} passed review and is now live on Feed."
message << "\n\nYour #{@bid} bid has been spent." if @paid
message << "\n\nView your shout-out: #{shout_out_url(@shout_out)}"
output_buffer.safe_concat "#{message}\n"
