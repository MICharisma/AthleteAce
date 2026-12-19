output_buffer << Payments::Bid.new(draft: @draft, available_cents: current_ace.credit_account&.available_cents.to_i).render_in(self)
