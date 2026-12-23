content_for :title, t("stadium_scene.label")
content_for :full_bleed, "true"

output_buffer << StadiumScene.render_in(self)
