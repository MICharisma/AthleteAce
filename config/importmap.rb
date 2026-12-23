pin "application"
pin "ahoy", to: "ahoy.js"
pin "analytics", to: "analytics.js"
pin "light-study", to: "light_study.js", preload: false # Light Study transport.js @ c525e22
pin "shared-ratings/dimension", to: "shared_ratings/dimension.js"
pin "shared-ratings/horizontal-drag", to: "shared_ratings/horizontal_drag.js"
pin "shared-ratings/suggestions-controller", to: "shared_ratings/suggestions_controller.js"
pin "shout-outs/draft-composer", to: "shout_outs/draft_composer_controller.js"
pin "shout-outs/reach-estimate", to: "shout_outs/reach_estimate.js"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin_all_from "app/javascript/lib", under: "lib"
pin_all_from "app/javascript/scene", under: "scene", preload: false
pin_all_from "app/javascript/stadium", under: "stadium", preload: false
