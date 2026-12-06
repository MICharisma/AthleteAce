namespace :shout_outs do
  desc "Seed development Feed posts, wallet bids, and unpaid checkouts without calling Stripe"
  task seed_demo: :environment do
    abort "This task requires the development environment." unless Rails.env.development?

    examples = [
      [ "Celtics", 25, :credit, "Love how quickly the ball moves when everyone makes the extra pass." ],
      [ "Warriors", 125, :credit, "The off-ball screens are half the fun of watching this team." ],
      [ "Heat", 300, :credit, "The way this team finds shooters in the corners is worth watching twice." ],
      [ "Dodgers", 750, :credit, "Nothing like the whole park getting loud with two strikes." ],
      [ "Marlins", 50, :paid, "Here's to every kid who stayed for the last out and got a ball after the game." ],
      [ "Yankees", 475, :paid, "The outfield deserves a shout-out for making those deep drives look routine." ],
      [ "Florida Panthers", 1200, :paid, "Great example of how a hard forecheck can tilt the whole game." ],
      [ "Lightning", 2500, :paid, "The penalty kill is my favorite part of watching this team. Every clear feels earned." ],
      [ "Dolphins", 225, :declined, "The receivers' timing on those quick routes is so much fun to watch." ],
      [ "Magic", 1600, :declined, "A shout-out for the hustle on the glass. Those extra possessions add up." ]
    ]
    teams = examples.to_h do |mascot, *|
      team = mascot == "Florida Panthers" ? Team.find_by!(territory: "Florida", mascot: "Panthers") : Team.find_by!(mascot: mascot)
      [ mascot, team ]
    end

    accounts = [
      [ "Rosa Bennett", "rosa_on_the_road", false ],
      [ "Julian Park", "julian_box_score", false ],
      [ "Morgan Ellis", "morgan_feed_review", true ],
      [ "Priya Raman", "priya_bullpen", false ],
      [ "Deshawn Carter", "deshawn_the_kid", false ],
      [ "Nina Kowalski", "nina_ninth_inning", false ],
      [ "Theo Marsh", "theo_motor_city", false ],
      [ "Alina Suarez", "alina_buzzer", false ]
    ]
    aces = accounts.to_h do |name, handle, moderator|
      email = "#{handle}@feed.example.com"
      ace = Ace.find_by(email: email) || FactoryBot.create(:ace, email: email, username: handle,
        display_name: name, moderator: moderator, password: SecureRandom.hex(24), password_confirmation: nil)
      [ handle, ace ]
    end
    rosa, julian, reviewer = aces.fetch("rosa_on_the_road"), aces.fetch("julian_box_score"), aces.fetch("morgan_feed_review")

    # Regulars around the leagues keep several pages of live posts in the Feed.
    # Rows are [ handle, team or [first, last] player, bid cents, message, days
    # since approval ]. Spread bids and ages so the weighted draw has room to
    # work: fresh big bids feature, old small ones sink.
    crowd = [
      [ "rosa_on_the_road", "Cubs", 5000, "Wrigley on a Friday with the wind blowing out is as good as sports gets.", 0 ],
      [ "deshawn_the_kid", [ "Gerrit", "Cole" ], 4000, "Cole pounding the zone on three days rest is old-school pitching and I am here for it.", 0 ],
      [ "alina_buzzer", "Warriors", 3000, "The Warriors' ball movement in the fourth quarter is basketball played the way it was drawn up.", 0 ],
      [ "priya_bullpen", [ "Alexander", "Bregman" ], 900, "Bregman turning every at-bat into a battle is worth the price of admission.", 1 ],
      [ "nina_ninth_inning", "Red Sox", 750, "Fenway still shakes when the lineup turns over. Nothing in sports sounds like it.", 1 ],
      [ "julian_box_score", "Mets", 600, "The dugout clears on every home run like it is already October. That energy carries a city.", 2 ],
      [ "theo_motor_city", [ "Cody", "Bellinger" ], 800, "Bellinger robbing a home run and doubling in the next half inning is a whole highlight reel.", 1 ],
      [ "alina_buzzer", [ "Markus", "Betts" ], 1200, "Betts makes a hard game look like a weekend hobby. Watch one full game and try to argue.", 1 ],
      [ "rosa_on_the_road", "Padres", 500, "Petco in the late innings with the crowd on its feet is the best show in San Diego.", 2 ],
      [ "deshawn_the_kid", "Chiefs", 1500, "The Chiefs' two-minute drill is the closest thing football has to a bank shot.", 2 ],
      [ "priya_bullpen", [ "Michael", "Busch" ], 450, "Busch going first to third on a single tells you how this team is built.", 1 ],
      [ "nina_ninth_inning", "Mariners", 350, "That outfield keeps taking away doubles like it is nothing. Routine is the highest compliment.", 2 ],
      [ "theo_motor_city", "Blackhawks", 900, "A young Blackhawks team that backchecks that hard is going to be a problem for everyone.", 1 ],
      [ "julian_box_score", "Oilers", 1100, "The Oilers' power play moves the puck faster than the broadcast can keep up with.", 2 ],
      [ "alina_buzzer", [ "Jasrado", "Chisholm" ], 700, "Chisholm plays every inning like the game is on the line. You can feel it in the seats.", 2 ],
      [ "rosa_on_the_road", [ "Miguel", "Amaya" ], 300, "Amaya blocking balls in the dirt with runners on wins games quietly.", 2 ],
      [ "priya_bullpen", [ "Edwin", "Díaz" ], 850, "Díaz jogging in from the bullpen is the sound of a saved game before a pitch is thrown.", 0 ],
      [ "deshawn_the_kid", "Celtics", 600, "Boston turning a ten point deficit into a tie without a timeout is coaching in motion.", 3 ],
      [ "nina_ninth_inning", [ "Santiago", "Espinal" ], 250, "Espinal came up in the ninth and delivered like he had been planning it all week.", 3 ],
      [ "theo_motor_city", "Ravens", 400, "The Ravens' line paving a full quarter of rushing touchdowns deserves its own film.", 3 ],
      [ "julian_box_score", [ "Thomas", "Edman" ], 550, "Edman playing wherever the lineup needs him is the teammate every club wants.", 4 ],
      [ "alina_buzzer", "Magic", 300, "The Magic's length on defense makes every opponent's shot chart look like a mistake.", 4 ],
      [ "rosa_on_the_road", "Cubs", 250, "Sweeping a rival on a Sunday puts the whole week in a good mood.", 5 ],
      [ "priya_bullpen", "Red Sox", 150, "A ninth-inning rally on the road that silences an entire stadium. Beautiful.", 6 ],
      [ "deshawn_the_kid", "Bills", 900, "Buffalo trailing by a point in the snow and the whole stadium still believes. That is home field.", 2 ],
      [ "nina_ninth_inning", "Mets", 200, "A six-run first inning means you get to just watch the rest of the game smiling.", 5 ],
      [ "theo_motor_city", "Oilers", 180, "Kill penalties, win face-offs, and the standings take care of themselves.", 7 ],
      [ "julian_box_score", "Mariners", 100, "Even the seventh inning of a blowout sounds loud in that ballpark.", 8 ],
      [ "alina_buzzer", "Warriors", 260, "A no-look pass in traffic that leads to a layup is why the kids keep coming back.", 5 ],
      [ "rosa_on_the_road", "Blackhawks", 220, "A shootout winner under the old barn lights still feels like the best bargain in sports.", 4 ],
      [ "priya_bullpen", "Padres", 120, "Two-out hits with runners in scoring position are the heartbeat of a good team.", 9 ],
      [ "deshawn_the_kid", "Chiefs", 800, "That fourth-down conversion in the fourth quarter is why nobody leaves early anymore.", 3 ]
    ]

    posts = ShoutOut.transaction do
      rosa.with_lock do
        unless rosa.stripe_purchases.exists?(request_key: "demo-feed-wallet")
          FactoryBot.create(:stripe_purchase, :paid, ace: rosa, amount_cents: 5000, request_key: "demo-feed-wallet")
        end
        examples.map do |mascot, bid_cents, funding, message|
          ace = funding == :credit ? rosa : julian
          target = teams.fetch(mascot)
          draft = ace.shout_out_drafts.find_by(id: ShoutOutTarget.where(target: target).select(:shout_out_draft_id), message: message) ||
            FactoryBot.create(:shout_out_draft, author: ace, target: target, message: message)
          post = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version, bid_cents: bid_cents,
            payment_method: funding == :credit ? "credit" : "stripe")
          unless funding == :credit || post.stripe_purchases.exists?
            FactoryBot.create(:stripe_purchase, funding, ace: ace, shout_out: post, amount_cents: bid_cents)
            post.reload
          end
          if post.funding_status == "reserved" && post.moderation_status == "pending"
            MixingBoard::Review.call(record: post, actor: reviewer, action: "approve",
              revision: post.moderation_revision, status: post.moderation_status)
          end
          post
        end
      end
    end

    crowd_posts = ShoutOut.transaction do
      crowd.group_by(&:first).each do |handle, rows|
        ace = aces.fetch handle
        amount = rows.sum { |_, _, bid_cents, *, _| bid_cents }.fdiv(2500).ceil * 2500
        unless ace.stripe_purchases.exists?(request_key: "demo-feed-wallet-#{handle}")
          FactoryBot.create(:stripe_purchase, :paid, ace: ace, amount_cents: amount, request_key: "demo-feed-wallet-#{handle}")
        end
      end
      crowd.map.with_index do |(handle, target_key, bid_cents, message, days_ago), index|
        ace = aces.fetch handle
        target = target_key.is_a?(Array) ? Player.joins(:figure).find_by!(figures: { first_name: target_key.first, last_name: target_key.last }) : Team.find_by!(mascot: target_key)
        draft = ace.shout_out_drafts.find_by(id: ShoutOutTarget.where(target: target).select(:shout_out_draft_id), message: message) ||
          FactoryBot.create(:shout_out_draft, author: ace, target: target, message: message)
        post = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version, bid_cents: bid_cents, payment_method: "credit")
        if post.funding_status == "reserved" && post.moderation_status == "pending"
          MixingBoard::Review.call(record: post, actor: reviewer, action: "approve",
            revision: post.moderation_revision, status: post.moderation_status)
        end
        published = (days_ago.days + (message.size % 12 + 1).hours).ago
        MixingBoard::Decision.where(subject: post, action: "approve").update_all(created_at: published)
        submitted = published - (message.size % 30 + 1).minutes
        post.update_column :created_at, submitted
        draft.update_columns created_at: submitted, updated_at: submitted
        # Published styles are read-only, so the demo sets them below the model.
        style = { blast: ShoutOutStyle::BLASTS[index % ShoutOutStyle::BLASTS.size], boom: ShoutOutStyle::BOOMS[index % ShoutOutStyle::BOOMS.size] }
        draft.update_columns style
        ShoutOut.where(id: post.id).update_all style
        post
      end
    end

    # Rosa boosts a few of her posts: [ message start, cents, how far through its time live ].
    boosts = [ [ "Wrigley on a Friday", 1500, 0.4 ], [ "Petco in the late innings", 400, 0.7 ], [ "A shootout winner", 900, 0.5 ] ]
    ShoutOut.transaction do
      unless rosa.stripe_purchases.exists?(request_key: "demo-feed-boosts")
        FactoryBot.create(:stripe_purchase, :paid, ace: rosa, amount_cents: 5000, request_key: "demo-feed-boosts")
      end
      boosts.each do |message, amount, through|
        post = crowd_posts.find { |crowd_post| crowd_post.message.start_with?(message) }
        published = MixingBoard::Decision.where(subject: post, action: "approve").minimum(:created_at)
        boosted_at = published + through * (Time.current - published)
        ShoutOutBoost.purchase!(post: post, booster: rosa, amount_cents: amount, request_key: "demo-boost-#{post.id}")
          .update_columns created_at: boosted_at, updated_at: boosted_at
      end

      # Other fans boost Rosa's posts too: [ booster handle, message start, cents, how far through its time live ].
      fan_boosts = [ [ "julian_box_score", "Wrigley on a Friday", 800, 0.55 ], [ "priya_bullpen", "Wrigley on a Friday", 350, 0.8 ],
        [ "nina_ninth_inning", "Petco in the late innings", 600, 0.75 ] ]
      fan_boosts.each do |handle, message, amount, through|
        fan = aces.fetch handle
        key = "demo-feed-fan-boosts"
        FactoryBot.create(:stripe_purchase, :paid, ace: fan, amount_cents: 2500, request_key: key) unless fan.stripe_purchases.exists?(request_key: key)
        post = crowd_posts.find { |crowd_post| crowd_post.message.start_with?(message) }
        published = MixingBoard::Decision.where(subject: post, action: "approve").minimum(:created_at)
        boosted_at = published + through * (Time.current - published)
        ShoutOutBoost.purchase!(post: post, booster: fan, amount_cents: amount, request_key: "demo-boost-#{post.id}-#{handle}")
          .update_columns created_at: boosted_at, updated_at: boosted_at
      end
    end

    # Simulated readers: bigger bids reach more of them, spread across the days each post has been live.
    read = ShoutOut.live.where(id: posts + crowd_posts).to_a
    published = MixingBoard::Decision.where(subject: read, action: "approve").group(:subject_id).minimum(:created_at)
    views = read.sort_by(&:created_at).each_with_index.flat_map do |post, index|
      random = Random.new(index)
      live_for = Time.current - published.fetch(post.id)
      (12 + Math.sqrt(post.bid_cents) * 2).round.clamp(..180).times.map do |reader|
        viewed_at = published.fetch(post.id) + random.rand * live_for
        { shout_out_id: post.id, visitor_token: "demo-visitor-#{reader}", viewed_on: viewed_at.to_date, created_at: viewed_at }
      end
    end
    ShoutOutView.where(shout_out: read).where("visitor_token LIKE 'demo-visitor-%'").delete_all
    ShoutOutView.insert_all views, unique_by: :index_shout_out_views_once_per_visitor_per_day
    ShoutOut.where(id: read).update_all("views_count = (SELECT COUNT(*) FROM shout_out_views WHERE shout_out_views.shout_out_id = shout_outs.id)")

    live = ShoutOut.live.where(id: posts + crowd_posts).count
    puts "#{live} live shout-outs, #{posts.count { |post| post.funding_status == "unfunded" }} awaiting payment."
  end
end
