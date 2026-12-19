# frozen_string_literal: true

class Moderation::Comparison < ApplicationComponent
  register_value_helper :number_to_percentage

  def initialize(item:, providers:, evaluations:, url:)
    @item = item
    @providers = providers
    @evaluations = evaluations
    @url = url
  end

  def view_template
    section(class: "mb-panel") do
      h2(class: "profile-section-title") { "AI comparison" }
      p(class: "mb-subtitle") { "Jev and Luna offer recommendations. Your decision controls publication." }
      provider_status
      p(class: "mb-caption") { "Configured keys do not confirm provider availability. Each comparison records its result or failure." }
      div { button_to "Compare with AI", @url, params: { comparison_key: SecureRandom.uuid }, class: "mb-button" }
      @evaluations.each { |evaluation| result evaluation }
    end
  end

  private

  def provider_name(provider)
    provider == "jev" ? "Jev" : "OpenAI Luna"
  end

  def provider_status
    ul(class: "moderation-providers", aria: { label: "AI provider configuration" }) do
      @providers.each do |client|
        li { "#{provider_name client.provider} · #{client.configured? ? 'Key configured' : 'Key missing'}" }
      end
    end
  end

  def result(evaluation)
    article(class: "moderation-evaluation") do
      h3 { "#{provider_name evaluation.provider} · #{evaluation.choice&.titleize || evaluation.status.titleize}" }
      p(class: "mb-caption") do
        plain "Revision #{evaluation.revision}"
        plain " · older content" if evaluation.revision != @item.moderation_revision
        plain " · #{evaluation.model}"
      end
      if evaluation.status == "completed"
        statistics evaluation
      else
        p { evaluation.error_code&.humanize || "Comparison in progress" }
      end
    end
  end

  def statistics(evaluation)
    confidence = number_to_percentage(evaluation.answer["confidence"] * 100, precision: 1)
    cost = evaluation.estimated_usd ? "$#{Kernel.format('%.8f', evaluation.estimated_usd)} estimated" : "Cost unknown"
    p { "Confidence #{confidence} · #{evaluation.input_tokens || 'Unknown'} input tokens · #{cost} · #{evaluation.latency_ms} ms" }
  end
end
