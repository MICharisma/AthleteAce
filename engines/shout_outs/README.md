# Shout-outs engine

ShoutOuts provides the feed, ranked posts, draft composer, recipient links, boosts, reactions, views, and reports. Each Rails app runs its own copy against its database. The engine requires PostgreSQL, Rails 8.1, Pagy 43, and Turbo.

## Install the feed

1. Add the gem to the host application. Configure the account model before installing the migrations. Its primary key and recipient primary keys must use UUIDs.

   ```ruby
   # config/initializers/shout_outs.rb
   ShoutOuts.account_class_name = "Fan"
   ShoutOuts.web_adapter = -> { FanShoutOutWeb }
   ShoutOuts.funding_adapter = -> { FanShoutOutFunding }

   Rails.application.config.to_prepare do
     ShoutOuts::TargetHandler.registry = { "Recording" => ShoutOuts::TargetHandler }.freeze
   end
   ```

2. Run `bin/rails shout_outs:install:migrations` and `bin/rails db:migrate`. The install migration creates seven tables and points account foreign keys at the configured model's table. AthleteAce upgrades with `AdoptShoutOutFeedSchema` because its historical migrations already created those tables.
3. Add `ShoutOuts::Routes.draw(self)` inside the host's routes. The default feed opens at `/feed`. The routes accept host controller overrides for the feed, permalink, and submission screens. Pass `checkout: true` when the host provides the payment action and boost controller. The host also enables the card’s boost link by returning true from `boosts?`.
4. Load the `shout_outs/feed` and `shout_outs/effects` stylesheets, or provide those styles through the host theme. Register the packaged Stimulus controller at `shout_outs/draft_composer_controller.js` as `draft-composer`. The host layout loads Turbo and Stimulus. Configure Action Cable in the host for live updates.

## Host adapters

Subclass `ShoutOutsWeb` and implement `current_account(controller)`, `authenticate!(controller)`, `sign_in_path(view)`, and `target_groups(query, account)`. Target groups map a display label to a list of allowed records. The account must come from the host's authenticated session. Override the posting permission, style, or presentation methods where the host supplies them. The default bid form sends `payment_method: "credit"` and an integer `bid_cents`. Override `submission_partial` to offer other payment methods or form fields. Override `bid_cents(params)` if the form accepts another amount format.

The default view counter uses a session token. A host can override `visitor_token` to apply its own analytics exclusions.

The funding adapter provides `reserve_bid?(payment_method, bid_cents)` and `apply!(account:, source:, kind:, available_delta:, reserved_delta: 0)`. Validate the payment method and amount in `reserve_bid?`. Return true to reserve immediately or false to leave a post unfunded until the host confirms payment and calls `reserve_credit!`. Key ledger operations by source type, source ID, and kind. Apply the changes in the same database transaction as the feed record. The operation kinds are `reserve`, `capture`, `release`, `boost`, `boost_cancelled`, and `refund`. Raise on a failed operation, including insufficient funds, to roll back the feed change. AthleteAce's adapter delegates to its existing credit ledger. Its wallet, checkout, Stripe webhook, and boost controls live in AthleteAce.

The host authorizes reviewers and records review decisions. Check the review revision and current state under the post lock. Approve or reject a pending post, or hide an approved post. Call `settle_review!(action)` and write `approved`, `rejected`, or `hidden` respectively in that transaction. Settlement raises `ShoutOuts::ReviewConflict` when the post cannot move forward. The engine records the first approval time. Set `post_extension_name` to a host concern for optional Post associations or audit callbacks. Set `event_handler` to a callable taking an event name, account, and keyword properties to capture feed analytics.

The classes `ShoutOut` and `ShoutOutBoost` retain their persisted names for polymorphic references and ledger keys. AthleteAce's migration keeps the original row IDs, renames account columns in place, and copies the first recorded approval time.

## Target handlers

Map each model class name to a handler class in `ShoutOuts::TargetHandler.registry`. The default handler uses the record's name. Override `label` and `avatar` for display, `selectable_by?` for composer access, and `available?` for submission and approval. The card links to the record's polymorphic show route.

Override `self.contexts(kind)` to return a relation that selects `target_id` and `context_id` for filtering and grouping. Override `context(kind)` to return the current context record for display. Query target links with `in_context(kind, ids, types:)` or `with_context(kind, types:)`. AthleteAce registers Player, Team, and Activation. It saves each target's label at submission and resolves team, player, and league placement from the targets at query time. A post can appear on several walls. Each wall shows it once.

## Ranking and reach

`ShoutOutFeed.ranked(scope, seed:)` ranks the eligible posts with a session seed. It uses the post bid, first publication time, and spent boosts. Both the bid and boosts lose weight over time.

Initialize `ShoutOuts::ReachEstimate` with eligible live `posts:`, `ranking:`, first-page `slots:`, and `post_id:`. Pass `nil` for a bid or the live post ID for a boost. Call `inputs(visitor_days:)` with the count of distinct visitor-days over the last 28 complete days. Render `shout_outs/reach_estimate` with `estimate:` and `kind:` set to `:bid` or `:boost`. The packaged `shout_outs/reach_estimate.js` exports `estimatedViews` for a host's payment form.
