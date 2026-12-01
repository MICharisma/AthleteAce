# Shout-outs engine

AthleteAce loads this engine as a path gem. It provides message validation, Blast and Boom options, PostgreSQL feed ranking, and the reach estimate and its checkout partial.

The ranking query takes a relation of spent boosts and a SQL expression for the post's publication time. Pass the eligible posts and a visitor seed to `ShoutOuts::FeedRanking#ranked`. The query expects `bid_cents` on posts and `shout_out_id`, `amount_cents`, and `created_at` on boosts. AthleteAce supplies its approval timestamp with a creation-time fallback.

Initialize `ShoutOuts::ReachEstimate` with the eligible live `posts:`, `ranking:`, first-page `slots:`, and `post_id:`. Pass `nil` for a bid or the live post ID for a boost. Call `inputs(visitor_days:)` with the count of distinct visitor-days over the last 28 complete days. AthleteAce gets that count from Ahoy and excludes visits tied to the post's author.

Pass the result as `estimate:` and either `:bid` or `:boost` as `kind:` to the `shout_outs/reach_estimate` partial. AthleteAce pins the browser module as `shout-outs/reach-estimate`. Its payment controller imports `estimatedViews` and updates the partial when the amount changes.

The host currently provides routes, persistence, the composer and card UI, analytics, and payment and review workflows. Each app will have its own feed and credit balance and use its own sign-in.

## Target handlers

Map each supported model class name to a handler class in `ShoutOuts::TargetHandler.registry`. Override `label` and `avatar` for display, `selectable_by?` for composer access, and `available?` for submission and approval. Override `self.contexts(kind)` to return a relation selecting `target_id` and `context_id` for query-time filtering and grouping, and `context(kind)` to return the current context record for display.

Include `ShoutOuts::TargetLink` in the host's target link model to gain `in_context(kind, ids, types:)` and `with_context(kind, types:)`. AthleteAce registers Player, Team, and Activation. It saves each target's label at submission and resolves team, player, and league placement from the targets at query time. Feed queries select posts by matching target rows, so one post can appear on several walls and appears once per wall. One post has one bid, even when it has several recipients.

To make a new type searchable in AthleteAce, add a result source in `ShoutOutDraftsController#targets`. The card uses the target's polymorphic show route.
