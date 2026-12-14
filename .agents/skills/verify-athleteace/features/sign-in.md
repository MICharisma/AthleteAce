# Sign in

A fan signs in with email and password to save ratings and rounds. A wrong password keeps them on the form with an error. Google and "Sign in with Rizz" buttons sit above the form, but they go to outside services.

## Sub-features

- `signin-success`: valid lab credentials leave `/aces/sign_in`, and the header no longer offers `Sign In`.
- `signin-bad-password`: a wrong password stays on the form and shows "Invalid Email or password."
- `signin-return`: a page that requires sign-in (such as starting a round) returns the fan there after they sign in.
- `signin-external`: the Google and Rizz buttons are present but out of scope. Report them as not verified.

## How to get to it (user POV)

- Choose `Sign In` in the top bar.
- Choose `Sign in to start` on the round setup page, or `Sign in to play` on the preview.

## Driving it with journey.rb

Preconditions: a healthy run, signed out.

- **Success.** Run `sign_in lab.fan2@example.test`, `expect_no Invalid`, `shot signed_in`.
- **Bad password.** Run `visit /aces/sign_in`, `fill ace[email]=lab.fan2@example.test`, `fill ace[password]=wrong-password`, `click Sign in`, `expect_path /aces/sign_in`, `expect Invalid Email or password`, `shot rejected`.
- **Return to page.** Run `visit /play/rounds/new`, `click Sign in to start`, fill the form, `click Sign in`, then `expect Start round`.

## Gotchas

- The header link reads `Sign In` and the form's submit reads `Sign in`. `click` matches text exactly, so the two don't collide.
- The `sign_in` step reads the lab password from `db/oaken/base.rb`. Don't paste the password into evidence or reports.
