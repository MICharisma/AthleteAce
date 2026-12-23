content_for :title, t("stadium_scene.label")
content_for :full_bleed, "true"
turbo_exempts_page_from_preview # a preview would build the stadium twice

output_buffer << StadiumScene.render_in(self)
