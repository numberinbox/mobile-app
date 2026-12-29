# Decisions

Decisions taken on tmail-flutter, oldest first. Append only: a decision that changes gets a new entry that replaces the old one and cites it. Entry format: the `twake-decisions` skill of [linagora/twake-guidelines](https://github.com/linagora/twake-guidelines/blob/main/skills/twake-decisions/SKILL.md).

Categories: UX, UI, Product, Architecture, Infra, Tech.

## 2026-11-21, [Infra] Validate NumberInbox main with the synchronized toolchain

- Decision: NumberInbox main commits receive the analysis and test gate, and device validation uses the same branch and Flutter 3.47.9 toolchain with exact-commit CI and ancestry checks.
- Decided by: Manish Thakur, Codex chat, November 21, 2026, approving upstream synchronization and private CI alignment.
- Why: Published main commits need executable checks matching the synchronized app's SDK requirement.
- Scope: NumberInbox mobile CI and its device validation.

## 2026-11-22, [Infra] Keep analyzer warnings nonfatal in public CI

- Decision: NumberInbox public CI reports analyzer warnings and informational diagnostics without failing, while analyzer errors and command failures remain fatal; the inherited lint configuration stays unchanged.
- Decided by: Manish Thakur, Codex chat, November 22, 2026, approving the CI warning-handling fix.
- Why: The inherited analysis action fails on Dart's warning exit code despite its nonfatal warning settings, blocking exact-commit device validation after the upstream sync.
- Scope: The Analyze step in the public mobile-app workflow; Android/iOS device integration and backend configuration remain in private CI.

## 2026-11-22, [UX] Simplify welcome copy and retain large branding

- Decision: Phone entry uses “Your phone number”; verification uses “Enter SMS code”, “Sent to”, and “Change number”; both phases omit the tagline and agreement sentence while retaining the privacy link and existing large centered branding.
- Decided by: Manish Thakur, Codex chat, November 22, 2026, selecting “Simplify text only” and approving the TDD implementation plan.
- Why: Reduce repeated text while preserving a clear OTP destination and correction action.
- Scope: NumberInbox welcome view only; authentication, correction behavior, and the branding geometry in ADR 0125 remain unchanged.

## 2026-11-22, [UX] Preserve inherited privacy wording

- Decision: Replaces the footer portion of the decision of 2026-11-22, “Simplify welcome copy and retain large branding”: both welcome phases retain “By continuing, you are agreeing to our” above the Privacy policy link; approved NumberInbox phone and OTP copy remains.
- Decided by: Manish Thakur, Codex chat, November 22, 2026, directing preservation of upstream behavior except changes required by NumberInbox functionality.
- Why: The privacy sentence originates upstream and its removal is unnecessary for the custom OTP flow.
- Scope: NumberInbox welcome footer; future fork changes continue to follow the existing upstream-parity policy.

## 2026-11-29, [UX] Clear phone suggestion input before country resolution

- Decision: NumberInbox phone suggestion selection captures the candidate, clears the editor and closes suggestions before committing and opening country selection; cancellation retains the unresolved chip and genuine recipient edits still invalidate pending results.
- Decided by: Manish Thakur, Codex chat, November 29, 2026, approving the TDD country-selection race fix.
- Why: Opening the country sheet with populated input can trigger a duplicate blur commit and cause the valid resolved recipient to be discarded as stale.
- Scope: The NumberInbox phone-suggestion branch of the shared recipient widget; parser rules, controller revision guards, ordinary email entry and Outbox handling are unchanged.

## 2026-11-30, [UI] Remove the duplicate phone-entry heading

- Decision: Replaces the phone-heading portion of the decision of 2026-11-22, “Simplify welcome copy and retain large branding”: phone entry omits “Your phone number” and its associated gap, retaining the field's “Phone number” hint; verification keeps its heading and both phases retain upstream privacy wording.
- Decided by: Manish Thakur, Codex chat, November 30, 2026, identifying the heading as redundant and requesting the change.
- Why: The custom phone-entry field already identifies the required input.
- Scope: NumberInbox welcome phone-entry phase only.

## 2026-12-01, [UX] Defer raw phone country selection until commitment

- Decision: NumberInbox no longer synthesizes a “Select country” suggestion for phone-shaped input while typing; committing a local number through Done or a delimiter retains the existing country-resolution flow, and genuine contact/email autocomplete remains available.
- Decided by: Manish Thakur, Codex chat, December 1, 2026, requesting removal of the distracting popup and an updated Android build.
- Why: An unfinished number should not display a redundant country-selection prompt before the user commits it.
- Scope: The NumberInbox synthetic phone-suggestion fallback only; parser, stale-edit guards, and contact suggestions are unchanged.

## 2026-12-26, [Infra] Run mail inside the NumberInbox superapp with one sign-in

- Decision: The mail fork shares its sign-in with a host app, which uses it to fetch a chat pass; phone number rules and the country picker move to the shared `numberinbox_phone` package, and library versions are aligned with the chat fork.
- Decided by: Manish Thakur, Claude Code session, December 26, 2026, approving the superapp plan and its test-first implementation.
- Why: One phone number and one code should open both mail and chat, with the same number rules in both.
- Scope: Sign-in sharing, shared phone code and dependency versions; mail screens and behaviour are otherwise unchanged.

## 2026-12-29, [UI] Give Mail About its own badge

- Decision: Show a white rounded envelope on the shared green-to-blue Mail action gradient and title the page “About NumberInbox Mail.”
- Decided by: Manish Thakur, Codex chat, December 29, 2026, approving the test-first Mail About plan.
- Why: The envelope distinguishes Mail from the NumberInbox N/@ launcher and ties Mail About to the Compose and Send palette.
- Scope: The About screen in the superapp’s embedded Mail fork.

## 2026-12-29, [UI] Allow the superapp to supply its entry branding

- Decision: The host supplies the suite mark, wordmark, and action gradient for startup and phone sign-in. Standalone Mail keeps its default resources.
- Decided by: Manish Thakur, Codex chat, approving the NumberInbox superapp rebranding plan.
- Why: People see the suite identity from launch through sign-in and recognize the existing Mail identity inside the app.
- Scope: The mark, wordmark, and presentation of the Send code and Verify actions.
