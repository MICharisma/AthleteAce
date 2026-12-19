output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Play Preview"
  html.div(class: "round-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Play · preview" }
        html.h1(class: "page-title") { "Know every name" }
        html.p(class: "round-intro") { "Ten-name rounds that turn the players you watch into names you know, with spaced review for the ones you miss." }
      end
    end
    if @preview
      question = @preview.fetch("question")
      html.section(class: "round-panel") do
        html.h2(class: "profile-section-title") { "Try one · Team Match" }
        html.p(class: "round-caption") { question["season_name"] }
        html.h3(class: "page-title") { question.fetch("subject_name") }
        html.p do
          html.plain "Which team is this player "
          concat question["season_name"] ? "listed with for #{question['season_name']}" : "on"
          html.plain "?"
        end
        if @preview.key?("correct")
          html.p(role: "status", class: "profile-section-title") do
            concat @preview["correct"] ? "Correct" : "Not quite"
            html.plain ". "
            concat question.fetch("target_name")
          end
          html.p { "Sign in to start saved rounds and track your streak." }
        else
          concat(form_with url: play_preview_path do |form|
            concat form.hidden_field :token, value: @preview.fetch("token")
            html.div(class: "round-choices") do
              question.fetch("choices").each do |choice|
                concat button_tag choice.fetch("name"), type: "submit", name: "choice_id", value: choice.fetch("id"), class: "round-choice"
              end
            end
            concat button_tag "I don't know", type: "submit", name: "choice_id", value: "", class: "tool-button"
          end)
        end
      end
    else
      html.section(class: "round-panel") do
        html.h2(class: "profile-section-title") { "No preview question available" }
        html.p { "This scope needs recorded players and at least two teams. Explore Browse or choose another scope." }
        concat link_to "Browse", browse_path, class: "tool-button"
      end
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Ways to play" }
      html.ul do
        GameRound::GAMES.each_value do |name|
          html.li { name }
        end
      end
    end
    html.div(class: "round-summary-actions") do
      concat link_to "Sign in to play", new_ace_session_path, class: "game-button"
      concat google_sign_in_button || link_to("New here? Create a free account", new_ace_registration_path, class: "tool-button")
    end
  end
end
