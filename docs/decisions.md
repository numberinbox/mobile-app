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
