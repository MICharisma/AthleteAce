# frozen_string_literal: true

class FigureConnections::Card < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_value_helper :business_predicate_label
  register_value_helper :practice_predicate_label
  register_value_helper :relationship_period
  register_value_helper :compensation_label

  def initialize(claim)
    @claim = claim
  end

  def view_template
    article(class: "connection-card", id: dom_id(@claim, :public_card_for)) do
      case @claim
      when FigureBusinessRelationship then business @claim
      when FigurePracticeRelationship then practice @claim
      when AttributedStatement then statement @claim
      end
      p { @claim.context } if @claim.context
      render FigureConnections::Evidence.new(@claim.attestations)
    end
  end

  private

  def business(claim)
    p(class: "eyebrow") { business_predicate_label(claim) }
    h3 { link_to claim.business.name, business_path(claim.business) }
    p(class: "round-caption") { [ relationship_period(claim), compensation_label(claim) ].compact.join(" · ") }
    p { "Through #{claim.vehicle_name}" } if claim.vehicle_name
    p { claim.compensation_description } if claim.compensation_description
  end

  def practice(claim)
    p(class: "eyebrow") { practice_predicate_label(claim) }
    h3 { claim.protocol ? link_to(claim.protocol.name, protocol_path(claim.protocol)) : "General practice" }
    if claim.practices.any?
      associations claim.practices, protocol: claim.protocol
    elsif claim.protocol
      p(class: "round-caption") { "No practice interpretation recorded." }
    end
    blockquote { claim.interpretation } if claim.interpretation
    p(class: "round-caption") { relationship_period(claim) }
  end

  def associations(practices, protocol:)
    p do
      plain protocol ? "Connected with " : "Connected: "
      practices.each_with_index do |practice, index|
        plain ", " if index.positive?
        link_to practice.name, practice_path(practice), class: "connection-link"
      end
    end
  end

  def statement(claim)
    p(class: "eyebrow") do
      plain FigureConnectionsHelper::ATTRIBUTIONS.fetch(claim.attribution_kind)
      if claim.topic
        plain " · "
        link_to claim.topic.name, topic_path(claim.topic), class: "connection-link"
      end
    end
    blockquote(class: ("connection-quote" if claim.direct_quote?).to_s) { claim.direct_quote? ? "“#{claim.text}”" : claim.text }
    attribution claim
    about claim.figure_practice_relationship, claim.figure if claim.figure_practice_relationship&.published?
  end

  def attribution(claim)
    p(class: "round-caption") do
      if claim.observer_characterization?
        plain "Said about #{claim.figure.display_name} by "
        claim.observer ? link_to(claim.observer.display_name, figure_path(claim.observer), class: "tool-link") : plain(claim.observer_name.to_s)
      elsif claim.attributed_paraphrase?
        plain "Paraphrase of #{claim.figure.display_name}, not their exact words"
      else
        plain "In #{claim.figure.display_name}'s words"
      end
      plain " · #{claim.statement_date || "Date unknown"}"
      plain " · as #{claim.staff_tenure.title}, #{claim.staff_tenure.organization.name}" if claim.staff_tenure
    end
  end

  def about(relationship, figure)
    p(class: "round-caption") do
      plain "About: "
      label = [ relationship.protocol&.name, relationship.practices.map(&:name).to_sentence.presence ].compact.join(" as ")
      link_to label, figure_path(figure, anchor: "practices"), class: "tool-link"
    end
  end
end
