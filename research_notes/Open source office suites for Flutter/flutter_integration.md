# Flutter integration of ONLYOFFICE Docs and Collabora Online (state: 30 December 2026)

Method note. Most findings were read directly in official source repositories cloned on 30 Dec 2026 (repo HEADs of Oct to Dec 2026). `api.onlyoffice.com`, `docs.nextcloud.com`, `sdk.collaboraonline.com` and `support.google.com` were blocked by the network policy, so the official GitHub sources of the first two were used instead; the Collabora SDK site has no public source found, so Collabora facts come from its source mirror and SDK examples. GitHub issue pages were also blocked: issue claims marked **[search snippet]** come only from search results and were not opened. Nothing was run on a device.

## 1. WebView route: what must the host backend implement?

### Takeaway
Both editors run in a WebView and need a backend that you own. The blocking fact is licensing: **ONLYOFFICE Community (AGPL) is view-only in its mobile web editors; mobile editing needs a commercial Enterprise/Developer licence.** Collabora Online has no such split in its source, and Euro-Office (the 2026 AGPL fork of ONLYOFFICE) has mobile editing switched on in its released source.

### Cited Findings

**Mobile editing availability (decisive)**
- ONLYOFFICE's own edition table lists "Mobile web editors": Community no, Enterprise yes, Developer yes. The same table recommends Community for "up to 20" users and calls it "free and open source for non-critical use" — [DocumentServer Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/9d8ece172a23/Readme.md)
- In the AGPL source, the mobile editor stub returns `isSupportEditFeature = () => false` — [web-apps patch.jsx](https://github.com/ONLYOFFICE/web-apps/blob/f79972a400c3/apps/documenteditor/mobile/src/lib/patch.jsx). The user sees: "Using the free Community version, you can open documents for viewing only. To access mobile web editors, a commercial license is required." The same text exists for documents, sheets and slides — [en.json](https://github.com/ONLYOFFICE/web-apps/blob/f79972a400c3/apps/documenteditor/mobile/locale/en.json)
- The official Android and iOS WebView guides tell integrators to install "Enterprise or Developer" — [Android guide source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/get-started/how-it-works/mobile-integration/mobile-integration-on-android-devices.md), [iOS guide source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/get-started/how-it-works/mobile-integration/mobile-integration-on-ios-devices.md)
- Conflict: one Dutch-language ONLYOFFICE comparison page was reported to list mobile web editors under Community **[search snippet]** — [page](https://www.onlyoffice.com/nl/compare-editions.aspx). The Readme and shipped code contradict it; trust those.
- Euro-Office, tag v9.3.9 (8 Dec 2026): `isSupportEditFeature = () => true` for documents, sheets and slides — [documents](https://github.com/Euro-Office/web-apps/blob/v9.3.9/apps/documenteditor/mobile/src/lib/patch.jsx), [sheets](https://github.com/Euro-Office/web-apps/blob/v9.3.9/apps/spreadsheeteditor/mobile/src/lib/patch.jsx), [slides](https://github.com/Euro-Office/web-apps/blob/v9.3.9/apps/presentationeditor/mobile/src/lib/patch.jsx). A Cloudron changelog also mentions a fix "to keep documents editable on mobile" **[search snippet]** — [Cloudron forum](https://forum.cloudron.io/post/134491)
- Conflict: OpenCloud's docs say EuroOffice `ce` "offers the mobile view for reading only, `de` and `ee` also for editing" — [OpenCloud collaboration README](https://github.com/opencloud-eu/opencloud/blob/63f2d0fecfe0/services/collaboration/README.md). This disagrees with the v9.3.9 source; test on a phone before relying on either.
- Euro-Office licence: AGPL-3.0-only with additional Section 7 terms (attribution, notices, no trademark licence). It calls its own images "community builds for testing and contributing"; signed production builds are published by Nextcloud — [Euro-Office DocumentServer README](https://github.com/Euro-Office/DocumentServer/blob/main/README.md)
- Collabora: the phone/tablet layout opens read-only first and shows a floating edit button that switches to editing if the host returned `UserCanWrite` — [Permission.js](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/browser/src/control/Permission.js). No edition check was seen in that file. Licence is MPL-2.0 — [COPYING](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/COPYING)

**ONLYOFFICE-style JavaScript API (also applies to Euro-Office, as a fork)**
- Page loads `https://<docserver>/web-apps/apps/api/documents/api.js` and calls `new DocsAPI.DocEditor("placeholder", {type: "mobile", document, editorConfig, token, events})`; native code receives events through a JS bridge — [iOS guide source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/get-started/how-it-works/mobile-integration/mobile-integration-on-ios-devices.md)
- Host must provide:

| Host piece | Purpose |
|---|---|
| "Open" endpoint | Checks the user's role, returns the config signed as JWT. Contains `document.url`, `document.key`, `permissions`, `editorConfig.callbackUrl`, user, language |
| File download URL | Fetched by the document server, not by the phone |
| `callbackUrl` (POST) | Receives `status`, `key`, `url`, `users`; must reply with the documented success JSON or the editor shows an error |

- Callback statuses: 1 editing, 2 ready to save (about 10 s after the last editor closes), 3 save error, 4 closed unchanged, 6 force-saved while editing, 7 force-save error. On 2 and 6 the host downloads `url` and stores it — [callback handler source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/usage-api/callback-handler.md)
- Roles map to `permissions`: `edit:true` = edit; `edit:false, comment:true` = comment only; `edit:false` = view. Also `review`, `fillForms`, `download`, `copy`, `print` — [permissions source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/usage-api/config/document/permissions.md)
- The iOS demo signs the JWT inside the app with the server secret and loads a local HTML string — [iOS guide source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/get-started/how-it-works/mobile-integration/mobile-integration-on-ios-devices.md)

**WOPI (Collabora; ONLYOFFICE also supports it)**
- Minimum per Collabora's official Node sample — [wopi.js](https://github.com/CollaboraOnline/collabora-online-sdk-examples/blob/dc55f596ec9b/webapp/nodejs/routes/wopi.js), [index.js](https://github.com/CollaboraOnline/collabora-online-sdk-examples/blob/dc55f596ec9b/webapp/nodejs/routes/index.js):

| Endpoint | Method | Duty |
|---|---|---|
| `/wopi/files/{id}` | GET | CheckFileInfo: JSON with at least `BaseFileName`, `Size`; plus `UserId`, `UserCanWrite` |
| `/wopi/files/{id}/contents` | GET | GetFile: raw bytes |
| `/wopi/files/{id}/contents` | POST | PutFile: replace bytes |
| Editor launcher (own route) | GET | Reads `/hosting/discovery` on the office server for `urlsrc`, mints a token, renders a host page |

- Optional operations are POSTs marked by `X-WOPI-Override`: `PUT_RELATIVE` (save as), `RENAME_FILE`, and lock/unlock with `X-WOPI-Lock` when the host declares `SupportsLocks`. Saves carry `X-COOL-WOPI-IsModifiedByUser`, `IsAutosave`, `IsExitSave` — [WopiStorage.cpp](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/wsd/wopi/WopiStorage.cpp)
- Useful CheckFileInfo fields Collabora reads: `UserCanWrite`, `UserCanOnlyComment`, `UserCanOnlyManageRedlines`, `UserFriendlyName`, `IsAnonymousUser`, `PostMessageOrigin`, `EnableShare`, `DownloadAsPostMessage`, `DisablePrint/Export/Copy`, `WatermarkText`, `LastModifiedTime` — [WopiStorage.cpp](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/wsd/wopi/WopiStorage.cpp), [CheckFileInfo.cpp](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/wsd/wopi/CheckFileInfo.cpp)
- The host page POSTs `access_token` and `access_token_ttl` in a form targeting an iframe — [ONLYOFFICE host page source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/using-wopi/host-page.md). Collabora can take a replacement token in a running session — [Map.WOPI.js](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/browser/src/map/handler/Map.WOPI.js)
- ONLYOFFICE over WOPI: off by default ([overview](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/using-wopi/overview.md)); has `mobileView` and `mobileEdit` actions since 7.4 ([discovery](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/using-wopi/wopi-discovery.md)); honours `UserCanOnlyComment`, `UserCanReview`, `ReadOnly` ([CheckFileInfo](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/using-wopi/wopi-rest-api/checkfileinfo.md)). It offers less than the JS API: no plugins, no toolbar branding, proof keys instead of JWT ([comparison](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/using-wopi/api-vs-wopi.md))

**postMessage trap in a native WebView**
- Collabora only sends host messages (close, share, loaded) if `PostMessageOrigin` is set **and** `window.parent !== window.self` — [Map.WOPI.js `_postMessage`](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/browser/src/map/handler/Map.WOPI.js)

### Inferences
- Opening the Collabora URL directly as the top page of a WebView means the app gets no "close/share/loaded" events. Serve a small host page with the editor in an iframe and forward messages to Flutter. This is effectively what Nextcloud does.
- One WOPI host serves Collabora, Euro-Office and ONLYOFFICE, so it lowers lock-in. The ONLYOFFICE JS API route gives finer control but ties you to that family.
- Never copy the iOS demo's in-app JWT signing: the shared secret would ship in the app.
- `type: "desktop"` in a phone WebView may bypass the Community mobile limit technically, but it is a desktop UI and was not tested; do not plan on it.

### Gaps
- Collabora SDK site pages could not be read; the endpoint list comes from code.
- Current ONLYOFFICE prices not checked (other researchers' scope).
- Collabora's free CODE edition limits or usage terms not checked here.

## 2. Known problems inside Android WebView and iOS WKWebView

### Takeaway
The approach is proven (Nextcloud ships it), but keyboard, clipboard and file-picker behaviour need native glue. Budget for device testing, especially iPhone copy/paste and keyboard resizing.

### Cited Findings

**ONLYOFFICE family**
- WKWebView + SharedWorker: official iOS guide injects `delete window.SharedWorker;` at document start, in all frames — [iOS guide source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/get-started/how-it-works/mobile-integration/mobile-integration-on-ios-devices.md). Matches a blank-page report on iOS 16.1, acknowledged as bug 59604 **[search snippet]** — [forum](https://forum.onlyoffice.com/t/ios16-1-the-document-cannot-be-opened-and-the-screen-keeps-flashing/3271)
- Android demo needs `javaScriptEnabled`, `domStorageEnabled`, `javaScriptCanOpenWindowsAutomatically`, and uses `LOAD_NO_CACHE` — [Android guide source](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/get-started/how-it-works/mobile-integration/mobile-integration-on-android-devices.md)
- iPad reports: keyboard keeps reappearing ([thread](https://community.onlyoffice.com/t/on-screen-keyboard-keeps-showing-up-on-ipad/16205)), keyboard hides text in landscape ([thread](https://community.onlyoffice.com/t/ipados-landscape-mode-onscreen-keyboard-hides-text/12423)), predictive text missing ([thread](https://community.onlyoffice.com/t/on-ios-the-predictive-keyboard-suggestions-do-not-show-when-typing-but-appear-when-swiping/4546)) **[search snippets; some concern Safari or the native app]**

**Collabora**
- Clipboard: in the browser version rich content stays on the server; only HTML, plain text and PNG reach the system clipboard, so copying to other apps loses fidelity — [clipboard-handling.md](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/dev-notes/clipboard-handling.md)
- Nextcloud Android must inject a native paste key event because "Javascript cannot do this by itself" — [RichDocumentsEditorWebView.kt](https://github.com/nextcloud/android/blob/73e300dd8953/app/src/main/java/com/owncloud/android/ui/activity/RichDocumentsEditorWebView.kt). Its iOS counterpart is an empty handler (`// ?`), so paste help is not implemented there — [NCViewerRichdocuments.swift](https://github.com/nextcloud/ios/blob/cd72d7b4d55a/iOSClient/Viewer/NCViewerRichdocuments/NCViewerRichdocuments.swift)
- Clipboard issues in the tracker: #9281 "Copy and Paste functions are broken", #10089 Android spreadsheet paste **[search snippet; current state unverified]** — [issue list](https://github.com/CollaboraOnline/online/issues)
- iOS keyboard: Collabora published a dedicated WKWebView keyboard helper (Apache-2.0, Objective-C) — [SDK examples](https://github.com/CollaboraOnline/collabora-online-sdk-examples/tree/dc55f596ec9b/ios/CollaboraOnlineWebViewKeyboardManager). It refers to the old `loleaflet.html`, so compatibility with current versions is doubtful.
- Nextcloud iOS resizes the web view by hand on keyboard show/hide and refocuses the editor on return — [NCViewerRichdocuments.swift](https://github.com/nextcloud/ios/blob/cd72d7b4d55a/iOSClient/Viewer/NCViewerRichdocuments/NCViewerRichdocuments.swift)
- Minimum browser for Collabora's web UI: iOS 16.4, Chrome on Android 120 — [browser/package.json](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/browser/package.json). This app's iOS target is 15.0 (local file `ios/Podfile`, line 63-64).
- Regression risk: a June 2026 thread reports Collabora loading forever in the Nextcloud Android app after server 34.0.0 while the browser worked; reported fixed in the Collabora connector 11.0.1 **[search snippet]** — [thread](https://help.nextcloud.com/t/mobile-app-no-longer-opening-collabora-office-android/245919)
- Collabora's own Android app had slow loads caused by WebView `loadUrl` with long strings, solved by a websocket **[search snippet]** — [Collabora](https://www.collaboraonline.com/?p=49511). Lesson: do not push document bytes through the JS bridge.

**iOS 26 WebKit (all web editors)**
- Viewport stays shrunk after keyboard dismissal on iOS 26.0.1 ([WebKit 301857](https://bugs.webkit.org/show_bug.cgi?id=301857)); keyboard layout bug with WebView ([Apple forum](https://developer.apple.com/forums/thread/802159)) **[search snippets; fix status unverified]**

**Flutter plugins**
- `flutter_inappwebview`: latest stable 6.1.5 dates from 8 Oct 2024; 6.2.0-beta.3 from 4 Feb 2026 — [pub.dev API](https://pub.dev/api/packages/flutter_inappwebview). This app pins 6.1.0 (local `core/pubspec.yaml`, `workplace/pubspec.yaml`). Third-party forks exist, e.g. [flutter_inappwebview_forge](https://pub.dev/packages/flutter_inappwebview_forge), [Kontext fork](https://pub.dev/packages/flutter_inappwebview_ios_kontext).
- `webview_flutter`: 4.14.1, 7 Jul 2026, actively released — [pub.dev API](https://pub.dev/api/packages/webview_flutter)

### Inferences
- Keep `flutter_inappwebview` first: it is already in the app, and it supports document-start user scripts (needed for the SharedWorker fix and bridge) and JS handlers. Its slow stable release cadence is a risk; keep the editor behind a thin interface so it can be swapped.
- Cookies: use an isolated, non-persistent web view session with a one-time URL or token (Nextcloud iOS uses a non-persistent data store). Serve editor and host page under the same parent domain to reduce third-party-cookie trouble.
- Memory: one editor per web view, destroy it on close. Large sheets on low-end phones are the main unknown.

### Gaps
- No reliable benchmark of memory use or load time on phones was found for any of the editors.
- No verified ONLYOFFICE Android WebView issue was found; absence of evidence only.
- Flutter-specific keyboard/IME behaviour with these canvas-based editors is untested publicly.

## 3. Existing packages, native apps, deep links, and how Nextcloud does it

### Takeaway
There is no maintained Flutter package for either editor. Build a small in-house wrapper, following Nextcloud's one-time-URL pattern. Handing files to external office apps is only a fallback, because it loses live co-editing.

### Cited Findings

**Flutter packages**
- pub.dev search for "onlyoffice" and "collabora" returns icon packs and unrelated packages — [onlyoffice](https://pub.dev/packages?q=onlyoffice), [collabora](https://pub.dev/packages?q=collabora). One hit, `cloudoc` ("editing online documents, including server"), last published Feb 2023 — [cloudoc](https://pub.dev/packages/cloudoc)

**Official samples**
- ONLYOFFICE WebView demos (Kotlin, Swift), AGPLv3, HEAD May 2026 — [Android](https://github.com/ONLYOFFICE/editors-webview-android), [iOS](https://github.com/ONLYOFFICE/editors-webview-ios)

**Native apps**
- ONLYOFFICE's May 2026 licence guide lists its iOS/Android apps as free but under a commercial licence **[search snippet]** — [guide](https://onlyoffice.com/blog/2026/05/onlyoffice-license-and-trademark-policy). An older mirror states AGPLv3 for the Android app **[search snippet]** — [Gitee mirror](https://gitee.com/office-research/documents-app-android). The former GitHub repos `documents-app-android` / `documents-app-ios` could not be read from here (missing, private or blocked: undetermined).
- Collabora Office Android and iOS are open source in the same repository and run the engine **on the device** with a WebView UI — [android/README](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/android/README.md), [ios/README](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/ios/README.md). On Android the editor is an Android library module (min SDK 26) — [lib/build.gradle](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/android/lib/build.gradle). Building needs the full engine compiled per CPU type; iOS needs a Mac and yields many static archives.
- Collabora's Android app accepts `VIEW` and `EDIT` intents for `content://` and `file://` with ODF and Microsoft types — [AndroidManifest](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/android/app/src/main/AndroidManifest.xml)
- ONLYOFFICE documents the same handoff with Seafile: the external app edits the file, saves it back, and the storage app syncs it **[search snippet]** — [ONLYOFFICE blog](https://onlyoffice.com/blog/2022/06/onlyoffice-seafile-mobile-integration)

**How Nextcloud's mobile apps embed the editors**
- Generic flow: client lists editors, asks server for a one-time URL, loads it in an *unauthenticated* web view; the token is consumed on first open and the editor page then keeps its own session — [direct_editing.rst](https://github.com/nextcloud/documentation/blob/6e16b4d81d86/developer_manual/digging_deeper/direct_editing.rst)
- Collabora-specific: `POST /ocs/v2.php/apps/richdocuments/api/v1/document` with `fileid` returns the URL — [mobile_editor.md](https://github.com/nextcloud/richdocuments/blob/bf8ac4b142af/docs/mobile_editor.md)
- JS bridge named `RichDocumentsMobileInterface`: `close`, `share`, `documentLoaded`, `insertGraphic`, `paste`, `fileRename`, `downloadAs` (print, slideshow, export) — [mobile_flow.md](https://github.com/nextcloud/richdocuments/blob/bf8ac4b142af/docs/mobile_flow.md)
- ONLYOFFICE uses the generic bridge `DirectEditingMobileInterface` (`close`, `loaded`) — [directeditor.js](https://github.com/ONLYOFFICE/onlyoffice-nextcloud/blob/9f2148542cd3/src/directeditor.js)
- Android adds: file chooser for images, download listener, 10-second loading timeout, print, slideshow in a second web view — [EditorWebView.kt](https://github.com/nextcloud/android/blob/73e300dd8953/app/src/main/java/com/owncloud/android/ui/activity/EditorWebView.kt)

### Inferences
- A Flutter wrapper needs about the same surface: one-time URL call, web view, ~7 bridge messages, image picker, download/print, keyboard resize, refocus on resume.
- Embedding Collabora's on-device engine would enable offline editing but is a major native build project and gives no co-editing by itself. Not a first release choice.
- iOS has no equivalent "edit in place" intent; use share sheet/document interaction and expect a copy. (General platform knowledge, not sourced.)
- Intent handoff suits "open attachment locally", not "edit a shared document with contacts".

### Gaps
- Deep-link schemes for opening a *server* document in either vendor's app: none found, not verified as absent.
- How far Euro-Office's native mobile apps have progressed: press reports conflict.

## 4. Storage, permissions and sharing layer; what this app already has

### Takeaway
Neither editor stores files or manages sharing: you need a drive. The shortest path is Twake Drive / cozy-stack, because this app already talks to it and it already speaks the ONLYOFFICE protocol. Its gaps are no comment role seen, no WOPI (so no Collabora), and no phone-number sharing.

### Cited Findings

**Already in the local clone (HEAD 1222fa0, 14 Nov 2026)**
- ADR-0095 (`docs/adr/0095-external-drive-file-picker-integration.md`): drive address from OIDC `workplaceFqdn`; `POST /auth/token_exchange` turns the OIDC `id_token` into a drive token; `POST /intents` with action `PICK` returns an https URL shown in a web view; selected files go into the mail as links or attachments.
- ADR-0096 (`docs/adr/0096-postmessage-handshake-for-drive-intent-webview.md`): two-way message bridge. On mobile it injects a fake `window.parent` at document start that forwards to Flutter; origin and intent ID are checked. It admits mobile origin checks are "inherently weaker".
- Reusable code in `workplace/lib/`: `presentation/view/drive_intent_web_view_modal_mobile.dart` (full-screen web view with loading skeleton, error handling), `presentation/mixin/drive_intent_shims.dart`, `presentation/model/drive_origin_validator.dart`, `data/datasource_impl/workplace_drive_datasource_impl.dart` (upload into Drive; creates a public share link), `domain/usecase/exchange_drive_token_interactor.dart`.
- Limits: only the `PICK` action and only the `GET` permission are defined (`data/model/workplace_enums.dart`), so share links made today are read-only. `cozy/` is only a thin web bridge that detects running inside the Cozy container; nothing for mobile. No WOPI, ONLYOFFICE or Collabora code was found in `lib/`, `workplace/` or `cozy/`.

**Twake Drive / cozy-stack (both AGPL-3.0)**
- cozy-stack implements `GET /office/:id/open` (returns signed ONLYOFFICE config, including documents shared from another user's instance) and `POST /office/callback` — [office.md](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/docs/office.md). Server address and secrets are plain configuration — [cozy.example.yaml](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/cozy.example.yaml)
- Its documented office permissions are only `edit` true/false; no comment-only role appears in the office docs or office code read — [office.md](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/docs/office.md)
- Sharing: recipients or groups with a `read_only` flag, identified by contact, email or instance address — [sharing.md](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/docs/sharing.md). Shared drives can be a folder or a single file — [shared-drives.md](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/docs/shared-drives.md)
- S3-compatible storage backend supported — [s3.md](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/docs/s3.md)
- **Native-app login for a drive web view is already designed**: accepted ADR of 9 Jul 2026 lets a mobile app trade its drive token for a one-time `session_code` and open the drive web app already logged in — [ADR 002](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/docs/adr/002-adr-intent-mobile-session-code.md)
- Twake Drive declares `OPEN` as well as `PICK` for files — [manifest](https://github.com/linagora/twake-drive/blob/d62fe74320d3/manifest.webapp). It has switches to force read-only office on touch screens — [helpers.js](https://github.com/linagora/twake-drive/blob/d62fe74320d3/src/modules/views/OnlyOffice/helpers.js)

**Alternatives**

| Option | Office protocol | Sharing roles for documents | Fit |
|---|---|---|---|
| Own WOPI host + S3 | WOPI, any editor | Whatever you build | Most control; you build everything |
| Twake Drive/cozy-stack | ONLYOFFICE API only (as documented) | View, edit | Already wired in the app |
| Nextcloud | Collabora and ONLYOFFICE connectors | View, edit; comment for ONLYOFFICE | Most mature mobile pattern, second large platform |
| OpenCloud | WOPI service for Collabora, ONLYOFFICE, Microsoft | Viewer, editor, secure viewer; no commenter role seen | Lean, S3 driver, WOPI ready |
| Seafile | ONLYOFFICE / Collabora | Not verified | Weak evidence for in-app mobile editing |

- Nextcloud: ONLYOFFICE connector has extra `comment` permission — [ExtraPermissions.php](https://github.com/ONLYOFFICE/onlyoffice-nextcloud/blob/9f2148542cd3/lib/ExtraPermissions.php). The Collabora connector's CheckFileInfo sends `UserCanWrite` but no `UserCanOnlyComment` — [WopiController.php](https://github.com/nextcloud/richdocuments/blob/bf8ac4b142af/lib/Controller/WopiController.php)
- OpenCloud: WOPI service — [README](https://github.com/opencloud-eu/opencloud/blob/63f2d0fecfe0/services/collaboration/README.md); roles — [roles.go](https://github.com/opencloud-eu/opencloud/blob/63f2d0fecfe0/services/graph/pkg/unifiedrole/roles.go); S3 driver — [storage-users README](https://github.com/opencloud-eu/opencloud/blob/63f2d0fecfe0/services/storage-users/README.md)
- Seafile: a user on Community 11.0.13 could only download, not edit, inside the app **[search snippet]** — [forum](https://forum.seafile.com/t/embedded-file-editing-in-android-app-not-working/25030)
- A reusable open-source WOPI server exists: CS3 `wopiserver`, Apache-2.0, supports Microsoft, Collabora and ONLYOFFICE — [README](https://github.com/cs3org/wopiserver/blob/master/README.md). It targets CS3/science-storage back ends, so plain S3 use would need an adapter (inference).

**Role mapping**

| Role | ONLYOFFICE / Euro-Office JS API | Collabora (WOPI) |
|---|---|---|
| View | `edit:false`, `comment:false` | `UserCanWrite:false` |
| Comment | `edit:false`, `comment:true`, `mode:edit` | `UserCanOnlyComment:true` (exact combination with `UserCanWrite` to be tested) |
| Edit | `edit:true` | `UserCanWrite:true` |

### Inferences
- Minimum own drive for "share with contacts by phone number": tables for files, versions and grants (file, user, role); S3 objects; endpoints for create/list/share/revoke; phone-number-to-user lookup using the app's existing identity system; short-lived per-file tokens; a role check on every open **and every save**; notification by chat or mail. No product reviewed was seen to offer phone-number sharing, so this mapping is custom in every option.
- Fastest path given existing code: extend `workplace` from `PICK` to `OPEN`, adopt the `session_code` login, and point cozy-stack at **Euro-Office** instead of ONLYOFFICE Community to allow phone editing. It uses the ONLYOFFICE API, so compatibility is likely but **untested**.
- Path if Collabora is chosen: OpenCloud or an own WOPI host; cozy-stack would need a new WOPI service.
- The existing fake `window.parent` shim would probably also satisfy Collabora's `parent !== self` check, but an iframe host page is cleaner and gives real browser origin checks.
- The repository's fork policy (`AGENTS.md`) requires new features to be approved and recorded in a release plan or ADR, preferably in separate files. A new `office` package beside `workplace` fits that.

### Gaps
- Whether Linagora already runs Twake Drive with Euro-Office: not checked.
- Operational cost of running cozy-stack (one instance per user, CouchDB) was not sized.
- Seafile role support in Community Edition not verified.

## 5. App store rules for a WebView-based editor

### Takeaway
A web editor inside a real mail/chat/calendar app is low risk. The points needing work are in-app purchase for paid plans, reporting/blocking for shared content, and not requiring a separate office app.

### Cited Findings
Apple, guidelines last updated 16 Oct 2026 — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/):
- **4.2** app must be more than "a repackaged website".
- **4.2.3** app must work "without requiring installation of another app". This argues against depending on the ONLYOFFICE or Collabora apps.
- **2.5.6** web browsing must use WebKit (alternative engines need an entitlement).
- **2.5.2** no downloaded code that changes app features; **4.7** permits certain HTML5/JavaScript software not in the binary (mini apps, plug-ins, chatbots) and makes you responsible for it.
- **1.2** user-generated content needs filtering, reporting, blocking and contact details.
- **3.1.3(b)** plans bought elsewhere may be used in the app if also offered as in-app purchase; **3.1.3(c)** exempts sales only to organisations.
- **5.1.1(v)** apps with account creation must offer in-app account deletion.

Google Play:
- Apps that are just web views of existing sites are removed as webview spam or for lacking minimum functionality — [Android Developers Blog, 2020](https://android-developers.googleblog.com/2020/10/developer-tips-and-guides-common-policy.html) **[read via search summary; 2020, not current policy text]**

Real-world precedent: Nextcloud's published apps embed these editors by web view (source links in section 3).

### Inferences
- Disable editor plugins and macros on mobile at first: less review risk under 2.5.2/4.7 and less attack surface.
- Hide "Buy now" or upgrade links in the editor on iOS. ONLYOFFICE's licence-limit dialog contains a "Buy now" button ([Main.jsx](https://github.com/ONLYOFFICE/web-apps/blob/f79972a400c3/apps/documenteditor/mobile/src/controller/Main.jsx)), which could conflict with purchase rules.
- App is AGPL-3.0. Loading a separate server-side editor over HTTP is commonly treated as separate programs, but bundling AGPL editor code in the app is not the same case. Needs legal review; AGPL and App Store terms are also a known debated point.

### Gaps
- Current Google Play policy text blocked; verify at support.google.com before release.
- No documented store rejection of a WebView office editor was found (and none was searched exhaustively).
