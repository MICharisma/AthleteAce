class RollCallPrompt < Phlex::HTML
  def initialize(question)
    @question = question
  end

  def view_template
    h1(class: "roll-prompt", tabindex: -1, data: { round_target: "heading" }) do
      if @question.key? "clues"
        clues = @question.fetch("clues")
        clues.each_with_index do |clue, index|
          span(class: "roll-clue") do
            span(class: "roll-index") { "0#{index + 1}" } if clues.many?
            span { clue }
          end
        end
      else
        span(class: "round-cipher-name") { @question.fetch("scrambled_name") }
      end
    end
    p(class: "round-caption") { I18n.t("roll_call.cipher") } unless @question.key? "clues"
  end
end
