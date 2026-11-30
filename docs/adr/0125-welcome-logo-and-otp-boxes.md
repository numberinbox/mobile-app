# ADR 0125: Splash-sized welcome mark and six-box OTP presentation

Date: 2026-11-07. Status: implemented for review; physical SMS autofill pending.

The owner approved matching the phone-entry/OTP logo to the splash and replacing
the large OTP field with six outlined visual boxes. These are NumberInbox-only
branding and OTP presentation changes; upstream shared components are unchanged.

The shared welcome header retains its 104-unit layout slot, existing padding,
wordmark and positioning strategy. It centers the same 256-unit padded splash
canvas used by HomeView in an OverflowBox, yielding ~100 units of visible artwork
rather than ~80. Native splash assets and HomeView are unchanged. Natural layout
reflow between phases/keyboard states remains governed by the existing spacers
and scrollable view; no new global anchor or fixed vertical offset is introduced.

VerificationCodeField uses one existing code controller and one native TextField
with the retained otp_code_field key. Six pointer-ignored, semantics-excluded
slots display the digits; the native field retains editing, selection, paste,
numeric keyboard, Done submission and oneTimeCode autofill hints. The widget owns
only its focus node and listener wiring, never the parent's editing controller.
ASCII digits and the six-character limit are enforced at the UI boundary. No
automatic verification occurs at digit six. Existing explicit Verify, loading,
error clearing and controller/session lifecycle remain unchanged.

The code order is LTR within RTL views. Slots use navy tabular digits, the shared
teal focus accent, neutral idle borders and the existing theme error color. Their
height grows for large text. The English-only instruction follows the existing
welcome-screen language policy. No dependency, authentication API, resend flow,
controller refactor or automatic focus is introduced.

Platform editing-value tests verify the autofill input path, not SMS delivery.
Physical-device autofill and screen-reader acceptance remain device checks.

## OTP destination and phone correction

The verification phase displays the formatted international destination from the
successful OTP start. Verification uses that same E.164 value. The draft and
country picker are preserved when Change phone number returns to phone entry.
The action dismisses the code field, clears the local code and error, and leaves
the next SMS request to Send code. It is disabled throughout sign-in. Backend
expiry and rate limits still govern earlier codes.

### Verification

Baseline revision: `46fc264e4`.

- RED: `flutter test --no-pub test/features/starting_page/twake_welcome_view_test.dart test/features/starting_page/twake_welcome_controller_test.dart --name 'shows the SMS destination|ignores duplicate starts|does not verify a six-digit' --reporter expanded`.
  Three expected failures showed a missing destination, two OTP start requests
  for repeated Send, and one Verify request from phone entry.
- GREEN: `flutter test --no-pub test/features/starting_page test/features/numberinbox/phone_number_parser_test.dart test/branding/primary_action_palette_test.dart --reporter expanded`.
  All 123 tests passed, including correction, loading, keyboard activation, and
  large-text/RTL coverage.
- `flutter analyze --no-pub` reported 75 informational diagnostics and no
  warnings or errors. `git diff --check` passed.
- The owner reported the flow works. Separate Android and iOS simulator
  walkthroughs were not completed by Codex for this revision.

## Concise welcome copy (2026-11-22)

The owner selected text-only simplification over the compact verification header
shown in the design mockup. Both phases retain the existing splash-sized mark,
centered wordmark, assets and layout geometry. Phone entry reads “Your phone
number”. Verification reads “Enter SMS code”, then “Sent to” and the full bold
international destination on its existing separate line. The correction label is
“Change number”; its key and behavior are unchanged. Both phases remove the
brand tagline and agreement sentence and retain the existing Privacy policy link.

TDD: the two new `uses concise welcome copy` screen-contract tests failed against
the old headings before the view change. Regression coverage retains logo sizing,
OTP correction/loading, and keyboard activation; phone and verification layouts
cover 320/900-unit widths, keyboard insets, 200% text, and RTL.

- RED: `flutter test --no-pub test/features/starting_page/twake_welcome_screen_contract_test.dart --name 'uses concise welcome copy' --reporter expanded`: two expected missing-heading failures.
- GREEN: `flutter test --no-pub test/features/starting_page test/features/numberinbox/phone_number_parser_test.dart test/branding/primary_action_palette_test.dart --reporter expanded`: all 133 tests passed.
- Rendered phone and code widget previews at 390 × 844 for visual inspection; no screenshot goldens added.
- Device checks: no Android emulator connected. iOS simulators were available, but a live sign-in walkthrough was not completed; widget checks do not establish physical SMS delivery or autofill.
- `dart analyze --no-fatal-warnings .`: exit 0, existing 90 diagnostics and zero errors. `git diff --check` passed.

## Preserve the upstream privacy sentence (2026-11-22)

After confirming that the agreement sentence originates upstream, the owner
requested its retention. This supersedes the agreement-sentence removal above:
both phases again show “By continuing, you are agreeing to our” before the
existing Privacy policy link. The approved NumberInbox phone/OTP wording and
large branding remain. Screen-contract tests require the sentence in both phases.

## Remove duplicate phone heading (2026-11-30)

The owner requested removal of “Your phone number” because the phone field
already supplies the “Phone number” hint. The heading and its 16-unit gap are
removed only from phone entry. Verification keeps “Enter SMS code”; the large
branding and inherited privacy wording remain unchanged.
