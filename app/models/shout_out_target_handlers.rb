module ShoutOutTargetHandlers
  class PlayerTarget < ShoutOuts::TargetHandler
    def label
      target.display_name
    end

    def available?
      !target.name_withheld?
    end

    def selectable_by?(viewer)
      available? && Player.visible_to(viewer).exists?(target.id)
    end

    def placement
      { player: target, team: target.team, league: target.team&.league }
    end
  end

  class TeamTarget < ShoutOuts::TargetHandler
    def placement
      { team: target, league: target.league }
    end
  end

  class ActivationTarget < ShoutOuts::TargetHandler
    def label
      I18n.t("shout_out_drafts.targets.activation", player: target.player.display_name, campaign: target.campaign.name,
        season: target.campaign.season.label.presence || target.campaign.season.year.number)
    end

    def avatar
      target.player
    end

    def available?
      !target.player.name_withheld?
    end

    def selectable_by?(viewer)
      PlayerTarget.new(target.player).selectable_by?(viewer)
    end

    def placement
      { player: target.player, team: target.team, league: target.campaign.league }
    end
  end
end
