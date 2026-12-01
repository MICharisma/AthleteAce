module ShoutOutTargetHandlers
  class PlayerTarget < ShoutOuts::TargetHandler
    def self.contexts(kind)
      case kind
      when :player then Player.select("players.id AS target_id, players.id AS context_id")
      when :team then Player.select("players.id AS target_id, players.team_id AS context_id")
      when :league then Player.joins(:team).select("players.id AS target_id, teams.league_id AS context_id")
      end
    end

    def label
      target.display_name
    end

    def available?
      !target.name_withheld?
    end

    def selectable_by?(viewer)
      available? && Player.visible_to(viewer).exists?(target.id)
    end

    def context(kind)
      case kind
      when :player then target
      when :team then target.team
      when :league then target.team&.league
      end
    end
  end

  class TeamTarget < ShoutOuts::TargetHandler
    def self.contexts(kind)
      case kind
      when :team then Team.select("teams.id AS target_id, teams.id AS context_id")
      when :league then Team.select("teams.id AS target_id, teams.league_id AS context_id")
      end
    end

    def context(kind)
      case kind
      when :team then target
      when :league then target.league
      end
    end
  end

  # A player's season with one team. Its team and league stay with the campaign
  # after the player moves on.
  class ActivationTarget < ShoutOuts::TargetHandler
    def self.contexts(kind)
      case kind
      when :player then Activation.select("activations.id AS target_id, activations.player_id AS context_id")
      when :team then Activation.joins(:campaign).select("activations.id AS target_id, campaigns.team_id AS context_id")
      when :league then Activation.joins(campaign: :season).select("activations.id AS target_id, seasons.league_id AS context_id")
      end
    end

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

    def context(kind)
      case kind
      when :player then target.player
      when :team then target.team
      when :league then target.campaign.league
      end
    end
  end
end
