output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Shout-out revenue"
  concat(browse_header "Shout-out revenue", eyebrow: "Admin" do
    concat link_to "Export daily CSV", shout_out_revenue_path(days: @revenue.days, format: :csv), class: "tool-button"
  end)
  html.nav(class: "history-tabs", "aria-label": "Revenue range") do
    ShoutOutRevenue::RANGES.each do |days|
      concat link_to "#{days} days", shout_out_revenue_path(days: days), aria: { current: @revenue.days == days ? "page" : nil }
    end
  end
  html.p(class: "round-intro") do
    concat @revenue.from
    html.plain " to "
    concat @revenue.through
    html.plain " · UTC · today so far"
  end
  html.p { "Cash purchases come through Stripe. Shout-outs can use purchased or granted credit. Credit refunds stay in the wallet." }
  html.section(class: "shell-overview", "aria-label": "Period totals") do
    [["Cash purchases", "purchase"], ["Credit spent on approvals", "capture"], ["Reservations released", "release"], ["Refunded to credit", "refund"]].each do |label, kind|
      html.div(class: "round-panel") do
        html.p(class: "eyebrow") { label }
        html.strong { number_to_currency @revenue.totals.fetch(kind) / 100.to_d }
      end
    end
  end
  html.section(class: "round-panel") do
    html.h2(class: "profile-section-title") { "Current wallet balances" }
    html.p { "All-time balances, separate from the selected period." }
    html.p do
      html.plain "Available credit: "
      concat number_to_currency @available / 100.to_d
      html.plain " · Reserved credit: "
      concat number_to_currency @reserved / 100.to_d
    end
    html.p do
      concat pluralize @live_count, "live post"
      html.plain " now · "
      concat pluralize @paying_aces, "paying ace"
      html.plain " in this period"
    end
    html.p { "Card fees and net cash are unavailable. Actual Stripe balance-transaction data has not been synced; no fee estimate is included." }
  end
  html.section(class: "round-panel") do
    html.h2(class: "profile-section-title") { "Daily flows" }
    html.div(class: "revenue-table-wrap", tabindex: "0", role: "region", "aria-label": "Daily revenue table, scroll horizontally") do
      html.table(class: "revenue-table") do
        html.thead do
          html.tr do
            html.th(scope: "col") { "Date (UTC)" }
            html.th(scope: "col") { "Purchases" }
            html.th(scope: "col") { "Credit spent" }
            html.th(scope: "col") { "Released" }
            html.th(scope: "col") { "Credit refunds" }
          end
        end
        html.tbody do
          @revenue.daily.reverse_each do |date, row|
            html.tr do
              html.th(scope: "row") do
                concat date
                concat " · so far" if date == @revenue.through
              end
              ShoutOutRevenue::KINDS.each do |kind|
                html.td { number_to_currency row.fetch(kind) / 100.to_d }
              end
            end
          end
        end
      end
    end
  end
  html.section(class: "round-panel") do
    html.h2(class: "profile-section-title") { "Top targets by credit spent" }
    html.p(class: "round-caption") { "Approvals in this period, before any later credit refunds." }
    if @targets.any?
      html.ol(class: "wallet-history") do
        @targets.each do |name, count, amount|
          html.li do
            concat name
            html.plain " · "
            concat pluralize count, "approval"
            html.plain " · "
            concat number_to_currency amount / 100.to_d
          end
        end
      end
    else
      html.p { "No approvals in this period." }
    end
  end
end
