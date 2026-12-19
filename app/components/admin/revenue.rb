# frozen_string_literal: true

class Admin::Revenue < ApplicationComponent
  register_output_helper :browse_header

  PERIOD_LABELS = {
    "purchase" => "Cash purchases", "capture" => "Credit spent on approvals",
    "release" => "Reservations released", "refund" => "Refunded to credit"
  }.freeze
  DAILY_LABELS = {
    "purchase" => "Purchases", "capture" => "Credit spent",
    "release" => "Released", "refund" => "Credit refunds"
  }.freeze

  def initialize(revenue)
    @revenue = revenue
  end

  def view_template
    yield self
  end

  def heading
    browse_header "Shout-out revenue", eyebrow: "Admin" do
      link_to "Export daily CSV", shout_out_revenue_path(days: @revenue.days, format: :csv), class: "tool-button"
    end
  end

  def date_range
    nav(class: "history-tabs", "aria-label": "Revenue range") do
      ShoutOutRevenue::RANGES.each do |days|
        link_to "#{days} days", shout_out_revenue_path(days: days), aria: { current: @revenue.days == days ? "page" : nil }
      end
    end
    p(class: "round-intro") { "#{@revenue.from} to #{@revenue.through} · UTC · today so far" }
    p { "Cash purchases come through Stripe. Shout-outs can use purchased or granted credit. Credit refunds stay in the wallet." }
  end

  def period_totals
    section(class: "shell-overview", aria: { label: "Period totals" }) do
      ShoutOutRevenue::KINDS.each do |kind|
        div(class: "round-panel") do
          p(class: "eyebrow") { PERIOD_LABELS.fetch(kind) }
          strong { usd @revenue.totals.fetch(kind) }
        end
      end
    end
  end

  def wallet_balances(available, reserved, live_count:, paying_aces:)
    render RoundPanel.new("Current wallet balances") do
      p { "All-time balances, separate from the selected period." }
      p { "Available credit: #{usd available} · Reserved credit: #{usd reserved}" }
      p { "#{pluralize live_count, 'live post'} now · #{pluralize paying_aces, 'paying ace'} in this period" }
      p { "Card fees and net cash are unavailable. Actual Stripe balance-transaction data has not been synced; no fee estimate is included." }
    end
  end

  def daily_flows
    render RoundPanel.new("Daily flows") do
      div(class: "revenue-table-wrap", tabindex: "0", role: "region", aria: { label: "Daily revenue table, scroll horizontally" }) do
        table(class: "revenue-table") do
          thead do
            tr do
              th(scope: "col") { "Date (UTC)" }
              ShoutOutRevenue::KINDS.each { |kind| th(scope: "col") { DAILY_LABELS.fetch(kind) } }
            end
          end
          tbody { @revenue.daily.reverse_each { |date, row| daily_row date, row } }
        end
      end
    end
  end

  def top_targets(targets)
    render RoundPanel.new("Top targets by credit spent") do
      p(class: "round-caption") { "Approvals in this period, before any later credit refunds." }
      if targets.any?
        ol(class: "wallet-history") do
          targets.each do |name, count, amount|
            li { "#{name} · #{pluralize count, 'approval'} · #{usd amount}" }
          end
        end
      else
        p { "No approvals in this period." }
      end
    end
  end

  private

  def daily_row(date, row)
    tr do
      th(scope: "row") { "#{date}#{' · so far' if date == @revenue.through}" }
      ShoutOutRevenue::KINDS.each { |kind| td { usd row.fetch(kind) } }
    end
  end
end
