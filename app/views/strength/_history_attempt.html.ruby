output_buffer << Phlex::HTML.render_in(self) do |html|
  html.li(id: dom_id(attempt, :history), class: "history-attempt") do
    html.div(class: "history-attempt-heading") do
      html.span(class: "history-result #{attempt.correct? ? 'history-correct' : 'history-incorrect'}") do
        concat icon attempt.correct? ? "check" : "x", size: 16
        concat attempt.correct? ? "Correct" : "Incorrect"
      end
      html.span(class: "history-caption") { GameHistory::GAMES.fetch(attempt.game_type) }
      concat link_to "View round", game_round_path(attempt.game_round_id), class: "tool-link" if attempt.game_round_id
      html.time(datetime: attempt.created_at.iso8601,
        title: attempt.created_at.in_time_zone(current_ace.play_time_zone).strftime("%b %-d, %Y at %H:%M %Z"), class: "history-attempt-time") { "#{time_ago_in_words attempt.created_at} ago" }
    end
    html.div(class: "history-attempt-subject") { history_entity attempt.subject_entity, "Subject no longer available" }
    html.div(class: "history-answer") do
      unless attempt.correct?
        html.span(class: "history-caption") { "You chose" }
        concat attempt.answer_key&.capitalize || history_entity(attempt.chosen_entity, attempt.chosen_entity_id ? "Answer no longer available" : "No answer")
        concat icon "arrow-right", size: 16
      end
      html.span(class: "history-caption") { "Answer" }
      html.whitespace
      html.span { attempt.game_round.questions.fetch(attempt.round_position).fetch("target_name") } if attempt.options_presented.include?("yes")
      concat history_entity attempt.target_entity, "Answer no longer available"
    end
  end
end
