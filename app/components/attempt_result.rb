class AttemptResult < ApplicationComponent
  def initialize(attempt, miss_label: "Incorrect")
    @correct = attempt.correct?
    @miss_label = miss_label
  end

  def view_template
    span(class: "history-result #{@correct ? 'history-correct' : 'history-incorrect'}") do
      icon @correct ? "check" : "x", size: 16
      plain @correct ? "Correct" : @miss_label
    end
  end
end
