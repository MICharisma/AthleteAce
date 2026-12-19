output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p do
    html.plain "Your shout-out for "
    html.strong { @shout_out.target_name }
    html.plain " passed review and is now live on Feed."
  end
  if @paid
    html.p do
      html.plain "Your "
      concat @bid
      html.plain " bid has been spent."
    end
  end
  html.p { link_to "View your shout-out", shout_out_url(@shout_out) }
end
