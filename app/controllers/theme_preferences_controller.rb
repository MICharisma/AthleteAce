class ThemePreferencesController < ApplicationController
  skip_before_action :require_ace_identity

  def update
    theme = params[:theme].presence_in(Ace::THEMES)
    return head :unprocessable_content unless theme

    if current_ace
      current_ace.update! theme: theme
    else
      cookies.permanent[:theme] = { value: theme, same_site: :lax, httponly: true }
    end
    respond_to do |format|
      format.turbo_stream do
        confirmation = helpers.tag.span(t(".success"), class: "flash-notice",
          data: { theme_target: "confirmation", preference: theme, turbo_temporary: true })
        render turbo_stream: turbo_stream.update("theme-status", confirmation)
      end
      format.html { redirect_back fallback_location: root_path, status: :see_other, notice: t(".success") }
    end
  end
end
