# Refetches every Figure's names once a day, so a lost event can't leave a
# stale name standing, and adds names for newly synced Figures. Does nothing
# unless MAIN_CHARACTER_ENDPOINT is set.
class MainCharacterNamesRevalidateJob < ApplicationJob
  def perform
    MainCharacterNames.new.revalidate if MainCharacterNames.enabled?
  end
end
