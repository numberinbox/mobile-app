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

## 2026-11-24, [Infra] A fork pull request runs no code before a linagora member vouches for its head commit

- Decision: replaces the fork check of the PR image delivery, which let any fork run its tests and was approved by a comment tied to no commit: the Jenkinsfile starts with an `Authorize fork` stage: a pull request from a fork runs nothing of its own (build, tests, scripts, post actions) unless the fork owner is a linagora member, or a member approved its head commit, submitted a review "Build this please" on it, or commented "Build this please <sha>" with its full id. No credential is bound at pipeline level; `github` and `dockerHub` are bound only around the steps that use them (`withGithubCredential`, `withDockerHubLogin` with a throwaway Docker config). The block holding these helpers is the same in the Jenkinsfiles of twake-contacts-frontend, twake-calendar-frontend, twake-calendar-side-service, webadmin-proxy, tmail-flutter, esn-sabre, tmail-backend and twake-mail-admin, and is changed in all of them.
- Decided by: Benoit Tellier, after the twake-qa security review of twake-calendar-side-service (SEV-1, 2026-11-23); the pipeline of twake-contacts-frontend is the model.
- Why: the agents are persistent and shared, so code of a pull request that runs before the check can read a credential bound later in the same build, or leave a process behind for a later one. A review is tied to a commit by GitHub, unlike a comment, so a commit pushed after the approval is not built until a member reviews it again.
- Scope: `Jenkinsfile` and `JenkinsfileMobile`. The backend teardown in `post` runs only for an authorized build.

## 2026-11-25, [Architecture] On web basic auth, a sign out in one tab invalidates the login copy of every other tab through a marker in localStorage

- Decision: the basic-auth login of a tab lives in its sessionStorage next to a tag holding the sign-out marker (`basicAuthSignOutMarker` in localStorage) it was saved under. A user sign out replaces the marker. A tab whose tag no longer matches the marker rejects its requests, removes its own login copy and tag, and goes to the login page. Only the marker is read for this check, and the tab never clears shared data (Hive, marker, composer snapshots).
- Decided by: Dat H. Pham, in linagora/tmail-flutter#5163.
- Why: sessionStorage is per tab, so no other tab learns of a sign out, and the password stayed usable in the tabs left open. Another tab may already be signed in again, so a leaving tab must not touch shared data.
- Scope: web basic auth only; OIDC and mobile are unchanged. `authentication_info_cache_manager.dart`, `sign_out_marker_storage.dart`, `basic_auth_tab_guard.dart` and the request interceptors.

## 2026-11-25, [UX] A tab signed out from another tab keeps its open drafts

- Decision: before a tab with a revoked login goes to the login page, it saves a reload snapshot of every open composer. It leaves without the browser leave prompt.
- Decided by: Dat H. Pham, in linagora/tmail-flutter#5163.
- Why: the user loses nothing typed, and the dashboard prompt cannot trap a tab that has already dropped its login.
- Scope: `basic_auth_tab_guard.dart`, `composer_manager.dart`.

## 2026-11-25, [UX] On web basic auth, a same-origin app route opened in a new tab inherits the login

- Decision: same-origin app routes open in a new tab without `noopener`, so the tab inherits a copy of the sessionStorage login and does not ask for it again. Other links and print tabs open with `noopener`. A tab with an opener removes the composer and identity drafts it copied, then detaches the opener.
- Decided by: Dat H. Pham, in linagora/tmail-flutter#5163.
- Why: the new tab keeps working without a second sign in, and a draft stays owned by the one tab that created it.
- Scope: `app_route_tab_environment.dart`, `html_utils.dart`, `child_tab_session_cleaner.dart`, `mailbox_action_handler_mixin.dart`, `email_action_controller.dart`.

## 2026-11-27, [Architecture] Settings › Delegation › With me re-reads the session when its list of owners differs from the session

- Decision: when the With me list loads and names a different set of owners than the shown session's delegated accounts, the session is re-read once and handed to the dashboard, so the account switcher offers the same mailboxes as the list. A load that fails, or that a newer load replaced, triggers no re-read. Re-reading on resume and on `accountNotFound` stays with linagora/tmail-flutter#5162.
- Decided by: Dat Vu, in linagora/tmail-flutter#5188.
- Why: the session is read only at sign in, so a grant or a revoke made while the app runs reached the With me list but not the switcher, which then offered a mailbox the server refuses or hid one just granted.
- Scope: `delegated_to_me_notifier.dart`, `delegated_to_me_section.dart`.

## 2026-12-03, [Infra] Test the NumberInbox upstream merge locally before committing

- Decision: Merge Twake Mail v0.43.0 (6e61a0550) into a checkout based on NumberInbox main and validate the staged result locally before creating a merge commit. The phone-recipient smoke scenario commits the number with keyboard Done and verifies the resolved recipient chip.
- Decided by: Manish Thakur, Codex chat, December 3, 2026, requesting synchronization and local testing before committing.
- Why: The typing-time suggestion was removed in NumberInbox. The smoke test should exercise the same country selection and recipient confirmation as a user.
- Scope: This upstream sync and the NumberInbox phone-recipient smoke test.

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

## 2026-12-29, [Infra] Merge main into the superapp's mail code before its test release

- Decision: `superapp/one-sign-in` is merged into `main`, bringing Twake Mail 0.43.0 into the superapp, before the first superapp test build is released.
- Decided by: Manish Thakur, Claude Code session, December 29, 2026, choosing to merge first rather than release from the branch.
- Why: the store release builds only merged and tested code, and a test build without 0.43.0 would lag main.
- Scope: the merge and its conflict resolutions; behaviour on each side is kept.

## 2026-12-29, [Infra] Build the merged mail code with the superapp's libraries

- Decision: translations are generated from `tool/l10n` with the analyzer `intl_generator` supports, and the `jmap_dart_client` pin moves to `eb4f5fc`.
- Decided by: Claude Code, December 29, 2026, fixing what the merge requested by Manish Thakur broke.
- Why: the superapp's analyzer breaks `intl_generator`, and Twake Mail 0.43.0 needs the newer client to cap mail changes.
- Scope: `scripts/prebuild.sh`, `tool/l10n`, `pubspec_overrides.yaml`.

## 2026-12-29, [UI] Allow the superapp to supply its entry branding

- Decision: The host supplies the suite mark, wordmark, and action gradient for startup and phone sign-in. Standalone Mail keeps its default resources.
- Decided by: Manish Thakur, Codex chat, approving the NumberInbox superapp rebranding plan.
- Why: People see the suite identity from launch through sign-in and recognize the existing Mail identity inside the app.
- Scope: The mark, wordmark, and presentation of the Send code and Verify actions.

## 2026-12-29, [UI] Use the full NumberInbox Mail product name

- Decision: The Mail Settings and About labels use **About NumberInbox Mail**. Standalone Mail uses **NumberInbox Mail** as its launcher label, window title and entry wordmark. The host supplies the **NumberInbox** suite identity for shared sign-in.
- Decided by: Manish Thakur, Codex chat, approving the NumberInbox tool naming plan.
- Scope: User-visible naming. Keep the app identifiers and notification wording.

## 2026-12-30, [UI] Use the Mail gradient for web Send and dark-mode Compose

- Decision: The labeled Send action in the web composer and the sidebar and floating Compose actions in dark mode use the shared Mail gradient with white text and icons. This extends the button coverage in [ADR 0121](adr/0121-accessible-primary-action-gradient.md).
- Decided by: Manish Thakur, Codex chat, approving the NumberInbox Mail button consistency plan.
- Why: Mail users see the same primary action colors across platforms and themes.
- Scope: Web Send and dark-mode Compose, including the collapsed floating button. Existing action behavior and layout are preserved.

## 2026-12-30, [UI] Use the Mail name throughout the web entry

- Decision: The web title, install banner and app manifest display NumberInbox Mail. The install banner reuses the existing NumberInbox icon, and the storage quota copy uses the Mail product name.
- Decided by: Manish Thakur, Codex chat, requesting a cosmetic consistency audit across NumberInbox.
- Why: Match the name already shown by the standalone mobile app.
- Scope: Web entry labels, install artwork and translated quota copy. Retain protocol names, identifiers and attribution.

## 2027-01-02, [UX] Show a NumberInbox person by contact name, otherwise by number

- Decision: for a `+E164@numberinbox.com` address (a test build can name another domain with `NUMBER_MAIL_DOMAIN`), Mail shows the phone contact's name, then the name the sender gave, then the number alone, never the address. The app around Mail supplies the contact name through `model/lib/numberinbox/person_name.dart` and is told which country was chosen for a number saved without one. Replies, forwards, sent mail and copied addresses are unchanged.
- Decided by: Manish Thakur, Claude Code chat, January 2, 2027, approving the TDD plan to show people by name in every tab.
- Why: In NumberInbox a person is their phone number; the address behind it means nothing to the reader.
- Scope: Display only: `EmailAddress.asString`, the opened mail's sender and address details, the invitation card and local notifications. Other addresses behave as upstream.
