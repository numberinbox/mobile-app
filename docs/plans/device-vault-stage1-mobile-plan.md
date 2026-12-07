# Plan: Device vault — mobile Stage 1, server feature flag, no payment (mobile-app repo, branch `main`)

Date: 2026-12-07. Status: planned, not started.

## Context
Platform doc `numberinbox/platform:docs/plans/premium-device-vault-plan-2026-12-07.md` (draft for implementation
review; owner confirmed lifecycle decisions) specifies a "device vault" (paid in that draft; payment deferred here): after a message is read, the app saves
the raw message on the phone, verifies it against the server digest, then hard-deletes the server mailbox copy.
This plan covers **only the mobile-app Stage 1 work**. Decisions taken with the user:
- Scope: mobile Stage 1 only. Backend (the feature flag), Stalwart config and the server spike stay in the
  platform repo.
- **No payment or entitlement for now.** Access is a **server-side per-account feature flag**: the vault is
  available only when the server says it is enabled for this account, so nothing activates before the backend ships.
  No premium, price or upgrade wording anywhere.
- `Blob/get`: in-app method class (no library fork); pin `jmap_dart_client` to `eb4f5fc`.

Invariant for every change: **no server copy is destroyed unless the local copy is verified and committed.**

## Fork policy
NumberInbox-only feature. Code lives in a new fork-owned folder `lib/features/numberinbox/vault/`. Shared upstream
files get narrow, documented hooks only (listed below). Record the divergence in
`docs/adr/0128-device-vault-stage1.md`, linking the platform plan. No upstream behavior changes for
accounts without the feature flag.

## Prerequisites (check first, step 0)
- Flutter 3.47.9 (CI) supports Dart build hooks needed by `sqlite3` 3.x and `sodium` 4.x — confirm with a throwaway
  build of both packages on Android + iOS.
- Platform team adds the feature-flag field below (small backend change, no payment) or edits the contract, before
  step 6 merges.
- Server spike (platform doc "Order of work" step 1) results available before any pilot; does not block coding.

## Steps

### 1. Dependencies (pubspec.yaml)
- Pin `dependency_overrides.jmap_dart_client` `ref: main` -> `ref: eb4f5fcb2fd73d111eb24bb7857ed717da4319ae`
  (no lockfile change beyond `ref`).
- Add `sqlite3: ^3.9.x`, `sodium: ^4.1.x`, `crypto` (already transitive; declare). Reuse existing `path_provider`,
  `share_plus`, `file_picker`, `flutter_secure_storage`. Do not add `sqflite`, `drift`, `sqlite3_flutter_libs`,
  `sodium_libs`.
- Run `./scripts/prebuild.sh` (not `flutter pub get`).

### 2. JMAP additions (in-app, `vault/data/jmap/`)
- `GetBlobMethod extends GetMethod` (`Blob/get`, properties `digest:sha-256`, `size`), modelled on
  jmap_dart_client `lib/jmap/thread/get/get_thread_method.dart`; `GetBlobResponse`.
- `CapabilityIdentifier('urn:ietf:params:jmap:blob')` constant; vault requires it in the session, else disabled.
- `stateMismatch` handling: map the error type string locally in the vault API (no library change).
- Reuse the existing `Email/set destroy` path (the app's delete-permanently API in `lib/features/email` /
  thread data layer) via its repository; do not add a parallel destroy call.

### 3. Storage layer (`vault/data/`)
- `VaultPaths`: `<getApplicationSupportDirectory()>/vault/<accountId>/` with `vault.db` and
  `eml/<2-char prefix>/<emailId>.eml`; validate `emailId`/`accountId` against a strict charset before using them
  in paths (no traversal).
- `VaultDatabase`: single connection owner, `journal_mode=WAL`, `synchronous=NORMAL`, `busy_timeout=5000`,
  `user_version=1`, the `items` table + index exactly as in the platform doc; all state changes in transactions.
  Startup assert `sqlite_compile_option_used('ENABLE_FTS5')`.
- Startup recovery: delete orphan `*.eml.part`; reconcile `pending`/`verified` rows with files.

### 4. The vault loop (`vault/domain/` + `vault/data/`)
`VaultEngine.process(ids)` per platform doc steps 1-7:
1. `Email/get` (`id, blobId, threadId, size, receivedAt, mailboxIds, keywords`) -> `pending` rows.
2. Stream the blob from session `downloadUrl` to `<id>.eml.part` using core `DownloadManager`
   (`core/lib/data/network/download/download_manager.dart`) with the authorized Dio; app-support dir, not cache.
3. fsync/close, re-read, length == `size`, SHA-256 (`crypto`).
4. `Blob/get digest:sha-256` in small batches (<= 10); compare.
5. Rename `.part` -> `.eml`; commit `verified` + path + digest + metadata.
6. `Email/set destroy` for verified IDs only; per-ID `notDestroyed` handling.
7. Mark `destroyed`; unknown result -> `Email/get` reconcile before retry; retry only while the verified file exists
   and still hashes correctly.
Eligibility: read (`$seen`), mailbox role not sent/drafts/junk/trash. Backoff on 429/5xx with `attempts`; `failed`
after N attempts. One engine run at a time (mutex). Logs: category + counts only, never subjects/addresses/IDs
beyond counts.

### 5. Triggers (foreground only)
- `VaultController` (GetX, registered only when flag on + user enabled) subscribes to the existing "email marked read"
  success state on the dashboard and queues IDs; flushes while the app is resumed. Narrow hook in the shared
  read-marking flow: one optional callback, upstream default no-op.
- One-time catch-up when enabled: paged `Email/query` (`hasKeyword: $seen`, excluded roles), processed in batches.
- No background work in Stage 1.

### 6. Feature flag (contract, `vault/data/feature_flag/`)
- Proposed contract (confirm with platform, document in ADR): `GET {API_BASE_URL}/v1/features`,
  `Authorization: Basic <JMAP credential>` (same as `FcmRegistrationApi` / `AccountDeletionClient`),
  response `{ "deviceVault": bool }`. Backend owns per-account rollout; Stage 1 "one active phone" binding is also
  enforced there (flag true only for the account's current push registration) — confirm with platform.
- `VaultFeatureFlagRepository` interface; HTTP impl uses `platformApiOptions` timeouts. Any error, 404 or missing
  field => **disabled**. Re-checked on each app resume and before each engine run; memory cache only.
- Flag turned off later: hide the switch, stop vaulting, keep the local vault and the Vault list readable,
  delete nothing locally. No price, link, upgrade or "premium" text anywhere.

### 7. Recovery code and backup (`vault/backup/`)
- On enable: generate 256-bit key (`sodium` random), show once as recovery code with explicit "lost code = lost
  backup" confirm; store in `flutter_secure_storage` under an account-scoped key.
- Export: `VACUUM INTO` snapshot + referenced `.eml` files -> tar stream -> `sodium` secretstream
  (XChaCha20-Poly1305) -> temp file in app-support -> `share_plus` (iOS) / Android save-file picker; delete temp after.
- Import (clean install, same account signed in): pick file, enter code, decrypt+authenticate fully to a staging
  dir, validate entries (paths, hashes), then swap in. Wrong code / tampered file fails with nothing changed.
- Weekly export reminder (in-app banner on the Vault settings screen only, no push).

### 8. UI
- Settings: new `AccountMenuItem.vault` entry (narrow enum + switch-case patch in
  `lib/features/manage_account/presentation/model/account_menu_item.dart` and menu builder), visible only when
  the session has the blob capability. Screen: switch (flag on only), recovery-code setup, storage used, last run,
  errors, Export/Import, lost-phone warning, and the "vaulted mail leaves the inbox" note.
- Vault list: simple screen listing `destroyed` rows; subject/sender parsed from `.eml` on open; open uses the
  existing EML previewer (`lib/features/email_previewer`) on the local file; Reply/Forward via existing composer.
- No vaulted mail in inbox/search in Stage 1.

### 9. Platform rules
- Android `res/xml/data_extraction_rules.xml`: keep all `<cloud-backup>` excludes; in `<device-transfer>` replace
  the `file` exclude with `<include domain="file" path="vault/"/>` (include-list semantics transfer only the vault).
  `allowBackup="false"` already blocks API <= 30 backup; no `fullBackupContent` needed — state in ADR.
- iOS: small Swift file registering a method channel `numberinbox/vault_backup_exclusion` that sets
  `isExcludedFromBackupKey = true` on the vault dir; called on every launch and after vault dir creation. Register
  from `AppDelegate.swift` with a one-line call (narrow patch). Default file protection.
- Sign-out: vault kept; existing cleanup (`lib/features/cleanup`, `CachingManager.clearAll`) must not touch
  `vault/` (verify; it uses Hive/cache paths). Vault opens only for the same `accountId`.
- Account deletion (`account_deletion_page.dart`) success: wipe `vault/<accountId>/` and its secure-storage key.

## Tests (TDD; `test/features/numberinbox/vault/`)
Per platform doc test matrix, unit/integration with fakes for JMAP and filesystem:
- Happy path; truncated download; flipped byte vs digest; missing/altered `.eml` blocks destroy retry.
- Crash points: during download, after file before DB, after `verified`, mid-destroy (lost reply) -> resume, no
  unverified destroy, orphan `.part` removed.
- Server edges: 5xx/429 backoff, `notDestroyed` for one ID, already-deleted message, token expiry, `stateMismatch`.
- Feature flag: error/404/missing field => off; flag turned off stops vaulting and deletes nothing; flag-off
  account never vaults.
- Backup round trip; wrong code; tampered archive; path traversal entry rejected.
- Path validation rejects `../`, `/`, empty IDs.
- Logs contain no subject/address/email ID (existing `_CapturingLogHandler` pattern).
- Inherited tests unchanged: run affected `manage_account`, `email`, `cleanup` suites.

## Verification
- `./scripts/prebuild.sh`; `flutter analyze`; `flutter test test/features/numberinbox/vault/` plus affected suites.
- `bash scripts/check-integration-test-drift.sh --worktree` (integration tests untouched).
- Local drill (platform doc): Stalwart 1.2.1 + Postgres + S3-compatible store, real Android + iPhone: happy path,
  airplane mode, disk full, kill-during-download, backup exclusion (iCloud/Android cloud), export -> clean install ->
  import. Sections 3-5 of the matrix must pass before pilot.
- Security area review: `bash scripts/security-review.sh storage` and `platform` on the change.

## Out of scope
Payment and entitlement (deferred), backend/Stalwart work (except agreeing the flag contract), multi-phone, background download, auto cloud backup, Option B inbox merge,
vaulting Sent/Drafts. No commits or PRs until asked.
