output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p do
    html.plain "Your live shout-out for "
    html.strong { @shout_out.target_name }
    html.plain " was removed from Feed."
  end
  if @reason
    html.p do
      html.plain "Reviewer note: "
      concat @reason
    end
  end
  if @paid
    html.p do
      html.plain "Your full "
      concat @bid
      html.plain " bid, and any boosts on this post, were returned to your AthleteAce credit wallet."
    end
  end
  html.p do
    concat link_to "View your shout-out", shout_out_url(@shout_out)
    if @paid
      html.plain " · "
      concat link_to "Credit wallet", wallet_url
    end
  end
end
