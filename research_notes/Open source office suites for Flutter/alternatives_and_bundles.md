# Lighter, embeddable or bundled alternatives to ONLYOFFICE and Collabora (state: 30 December 2026)

Method note: repository, licence, tag and package facts were read directly from GitHub, npm and pub.dev on 2026-12-30. Items marked **[snippet]** come only from a search-result summary: the page itself was blocked by the network policy, so treat them as lower confidence. No product was installed or tested; quality statements are the vendors' own unless stated.

## 1. Does anything other than ONLYOFFICE or Collabora credibly cover docs + sheets + slides?

### Takeaway
Among the products checked, no fully open, independent third engine covers all three with real-time co-editing and Office files. The credible newcomer is Euro-Office, which is a fork of ONLYOFFICE, not a new engine. Univer is the only independent engine close to parity, but its slides, collaboration and Office import/export are proprietary.

### Cited Findings

**Comparison**

| Product | Licence | Docs / Sheets / Slides | Real-time co-editing | Office files | Mobile | Latest release seen (tag commit date) |
|---|---|---|---|---|---|---|
| [Euro-Office](https://github.com/Euro-Office/DocumentServer) | AGPL-3.0-only plus Section 7 terms | Yes / Yes / Yes | Yes | DOCX, XLSX, PPTX, ODF, PDF | Web editors; native Android alpha; iOS early | v9.3.10 (2026-12-19) |
| [ElixirOffice](https://github.com/leag1234/elixiroffice) | AGPL-3.0 | Yes / Yes / Yes | Yes (server version) | OOXML and ODF | Android tablets alpha | v1.0.0-rc.137 (2026-12-29), self-described beta |
| [CryptPad](https://github.com/cryptpad/cryptpad) | AGPL-3.0 | Yes / Yes / Yes, using Euro-Office editors | Yes, end-to-end encrypted | DOCX, XLSX, PPTX, ODF import/export | Browser only, limited | 2026.10.2 (2026-11-30) |
| [Univer](https://github.com/dream-num/univer) | Apache-2.0 core; proprietary extensions | Open: Docs, Sheets. Slides: commercial | Commercial | Commercial | Mobile web UI, no native SDK | v1.7.0 (2026-12-23) |
| [La Suite Docs](https://github.com/suitenumerique/docs) | MIT (some GPL export packages) | Block docs / No / simple slide mode of a doc | Yes | Imports DOCX; exports DOCX, ODT, PDF | Web | v6.2.0 (2026-12-17) |
| [Grist](https://github.com/gristlabs/grist-core) | Apache-2.0 core; paid edition | No / relational tables / No | Yes (multi-user product) | Excel import/export | Web | v1.7.24 (2026-12-29) |
| [AFFiNE](https://github.com/toeverything/AFFiNE) | Mixed: MIT, backend under EE licence | Notes and whiteboard; no Office suite | Yes | Not an Office editor | Not verified | v0.27.5 (2026-12-25) |
| [AppFlowy](https://github.com/AppFlowy-IO/AppFlowy) | AGPL-3.0 | Notion-style docs and databases; no Office sheet or slides | Via its cloud server | Not an Office editor | Flutter apps on iOS and Android | 0.16.0 (2026-10-28) |
| [Etherpad](https://github.com/ether/etherpad) | Apache-2.0 | Text pads only | Yes | Not verified | Web | v3.5.0 (2026-12-27) |
| [HedgeDoc](https://github.com/hedgedoc/hedgedoc) | AGPL-3.0 | Markdown only | Yes | No | Web | 1.12.3 (2026-11-27); 2.0 still alpha |

**Euro-Office**
- Fork of ONLYOFFICE. It is not standalone: it needs a platform that stores files. Signed production builds ship as "Nextcloud Office"; the Euro-Office builds are described as "community builds for testing and contributing" — [DocumentServer README](https://github.com/Euro-Office/DocumentServer)
- Listed contributors and supporters: Abilian, BTactic, EuroStack, IONOS, Nextcloud, Office.EU, Open-Xchange, OpenProject, Soverin, Tuta, XWiki — [Euro-Office profile](https://github.com/Euro-Office/.github/blob/main/profile/README.md)
- Its stated reasons for forking include ONLYOFFICE closing off mobile editing and shipping mobile apps with "extensive proprietary sections". This is the fork's own, partisan account — [Euro-Office profile](https://github.com/Euro-Office/.github/blob/main/profile/README.md)
- **Native mobile editors, AGPL-3.0:** "The Android editors open, edit, save and co-edit documents, spreadsheets, presentations and PDFs; the iOS editors are not started." Status is "early development"; only tag is v0.1.0-alpha.1 — [MobileEditors](https://github.com/Euro-Office/MobileEditors). Separate iOS repositories exist and had commits in December 2026, so the "not started" line may be stale — [editors-ios](https://github.com/Euro-Office/editors-ios), [documents-app-ios](https://github.com/Euro-Office/documents-app-ios)
- The mobile engine is a shared C++ layer (`eo::Document`) around the ONLYOFFICE-derived JS and conversion code. The Android app currently exposes Nextcloud only; other storages are hidden — [editors-engine](https://github.com/Euro-Office/editors-engine), [documents-app-android](https://github.com/Euro-Office/documents-app-android)
- Licence dispute: ONLYOFFICE alleged violations in March 2026 over its logo and trademark terms — [ONLYOFFICE blog](https://onlyoffice.com/blog/2026/03/onlyoffice-flags-license-violations-in-euro-office-project-by-nextcloud-and-ionos) **[snippet]**. Nextcloud argued the logo term was a removable "further restriction", and later noted ONLYOFFICE had changed its licence and that Euro-Office would adopt the new text — [Nextcloud blog](https://nextcloud.com/blog/euro-office-license-compliance-and-what-open-source-means/) **[snippet]**
- The current LICENSE matches that account: no logo-retention clause appears in the file, but visible UI notices must identify ONLYOFFICE as original developer, state the version may be modified, and link the licence. No trademark rights are granted — [LICENSE](https://github.com/Euro-Office/DocumentServer/blob/main/LICENSE)

**ElixirOffice**
- Keeps "the strong, mature engine of an existing open source suite" and rebuilds the interface to resemble Microsoft Office. Converter runs as WebAssembly in the browser — [README](https://github.com/leag1234/elixiroffice). Repository created 2026-10-11; a separate Android tablet alpha exists — [Android repo](https://github.com/leag1234/elixiroffice-android)

**CryptPad**
- Its 2026 changelog says it replaced the OnlyOffice-based applications with Euro-Office 9.3 — [CHANGELOG](https://github.com/cryptpad/cryptpad/blob/main/CHANGELOG.md)
- No dedicated mobile app is planned; the documentation lists "limited responsiveness for mobile usage" — [FAQ](https://github.com/cryptpad/documentation/blob/staging/FAQ.rst), [accessibility](https://github.com/cryptpad/documentation/blob/staging/user_guide/accessibility.rst)

**La Suite Docs**
- Features a presentation mode that splits a document on `---`, with PDF export. Not a PPTX editor. Some export features use BlockNote XL packages under GPL, removable with `PUBLISH_AS_MIT=true` — [README](https://github.com/suitenumerique/docs)

**Notion-like tools**
- AFFiNE: the README says the Community Edition is free to self-host under MIT, but `packages/backend` falls under a separate licence that requires a paid subscription for production use. **These conflict; needs legal reading before any use** — [LICENSE](https://github.com/toeverything/AFFiNE/blob/canary/LICENSE), [backend LICENSE](https://github.com/toeverything/AFFiNE/blob/canary/packages/backend/server/LICENSE)
- AppFlowy is built with Flutter and Rust and is on both app stores — [README](https://github.com/AppFlowy-IO/AppFlowy). Its server repository AppFlowy-Cloud is now archived (last push September 2026), a self-hosting risk — [AppFlowy-Cloud](https://github.com/AppFlowy-IO/AppFlowy-Cloud)

**Single-format components (would have to be stitched together)**
- SuperDoc (DOCX only): AGPL-3.0 or commercial, JavaScript/React, supports real-time collaboration, active in December 2026 — [superdoc/docx-editor](https://github.com/superdoc/docx-editor)
- IronCalc (spreadsheets only): MIT/Apache-2.0 Rust engine with XLSX reader and writer; v0.10.0 (2026-12-30), still pre-1.0 — [IronCalc](https://github.com/ironcalc/IronCalc)
- PPTist (slides only): AGPL-3.0; claims about 90% PPTX import and 95% export fidelity, and only "basic editing and previewing on mobile devices" — [PPTist](https://github.com/pipipi-pikachu/PPTist)
- Luckysheet is archived and points to Univer — [Luckysheet](https://github.com/dream-num/Luckysheet). FortuneSheet (MIT, sheets only) last tagged v1.0.4 in November 2025 — [fortune-sheet](https://github.com/ruilisi/fortune-sheet)

### Inferences
- The real choice is between two engine families: ONLYOFFICE-derived (ONLYOFFICE, Euro-Office, and apparently ElixirOffice) and LibreOffice-derived (Collabora). "Alternatives" with all three editors mostly repackage the first.
- ONLYOFFICE and Euro-Office share an integration interface closely enough that Linagora swaps the images. An app built against it should be able to change vendor later, subject to testing.
- Euro-Office's Android code is the most relevant development for a phone-first product, but alpha status, Nextcloud-only scope and immature iOS rule it out as a launch dependency. It is native code, so Flutter would need a platform view or separate activity.
- Stitching SuperDoc, IronCalc or FortuneSheet, and PPTist together means three data models, three collaboration designs and weak phone support. Not recommended.
- Grist and La Suite Docs complement an Office suite; neither replaces one.

### Gaps
- Collaboration and mobile details for AFFiNE, Etherpad and HedgeDoc come from general product descriptions and were not checked in depth, since none covers the three formats.
- The final legal status of the Euro-Office dispute was not confirmed from a primary page.
- No independent fidelity benchmark or phone test was found or run.

## 2. Which Univer features are open source and which are paid?

### Takeaway
Open source: the Sheets and Docs editors and formula engine. Paid or separately licensed: slides, collaboration server, version history, Office import/export, charts and pivot tables. The free licence found does not cover a public domain.

### Cited Findings
- The Apache-2.0 repository covers models, command system, formula and rendering engines, UI foundation, and Sheets and Docs editing — [Univer README](https://github.com/dream-num/univer)
- The Server SDK supplies "real-time collaboration, revision history, and Office file conversion" and is distributed and licensed separately. Commercial web plugins add charts, shapes, pivot tables and SmartArt — [Univer README](https://github.com/dream-num/univer)
- "Current Slides and Boards capabilities are separately distributed commercial products" — [Univer README](https://github.com/dream-num/univer)
- "Freemium evaluation includes watermarks and feature limits" — [Univer README](https://github.com/dream-num/univer)
- Confirmed in the packages: version 1.7.0 of the `@univerjs-pro` collaboration, exchange, pivot and chart packages declares "Univer Office SDK Licensing", while `@univerjs/core` declares Apache-2.0 — [collaboration](https://www.npmjs.com/package/@univerjs-pro/collaboration), [exchange-client](https://www.npmjs.com/package/@univerjs-pro/exchange-client), [core](https://www.npmjs.com/package/@univerjs/core)
- Univer's full-suite app Open Workspace is Apache-2.0, but embeds the proprietary SDK. Its automatic free licence covers only `localhost`, `127.*`, `10.*`, `172.*` and `192.*`, and one collaboration server — [README](https://github.com/dream-num/openworkspace), [installation guide](https://github.com/dream-num/openworkspace/blob/HEAD/docs/guides/installation.md)
- OfficeLab likewise calls the embedded SDK components "proprietary" — [OfficeLab](https://github.com/dream-num/officelab)
- Mobile: "Univer has no native SDK, so an app draws lists, navigation and notifications natively and opens documents in a WebView on the page's mobile editors." On phones, sheets lose notes, pivot charts and slicers; docs and slides lose version history — [clients design doc](https://github.com/dream-num/openworkspace/blob/HEAD/docs/design/clients.md)

### Inferences
- Adopting Univer for the full suite means building on a proprietary dependency with negotiated pricing. For an AGPL-3.0 app, combining it with proprietary SDK code also needs legal review.
- Using only the open core means building collaboration, DOCX/XLSX conversion and the whole slides editor in-house.
- Its mobile design (native shell plus WebView editors, short-lived per-file session) is a useful pattern regardless of engine.

### Gaps
- Prices, user caps and exact free-tier limits: univer.ai and docs.univer.ai are blocked. Search summaries say the licence sets concurrent connections, authorised domains and document types — [Univer server licence docs](https://docs.univer.ai/server/license) **[snippet]**.

## 3. What do Linagora Twake Workplace and Twake Drive (Cozy) use?

### Takeaway
ONLYOFFICE Docs for Word, Excel and PowerPoint files, with La Suite Docs for notes and Grist for relational tables. Linagora also builds Euro-Office and ElixirOffice images. Its mobile Drive app opens the web editor in an in-app browser; it has no native editor.

### Cited Findings
- The Twake.AI Kickstart stack lists Office, Docs (La Suite Docs) and Grist as separate user apps — [twake-workplace-docker README](https://github.com/linagora/twake-workplace-docker)
- Default image is `onlyoffice/documentserver:9.4.0.1`, with PostgreSQL, RabbitMQ and JWT signing. `ONLYOFFICE_IMAGE` can point to Linagora's own build — [onlyoffice_app compose file](https://github.com/linagora/twake-workplace-docker/blob/main/onlyoffice_app/docker-compose.yml)
- It pins La Suite Docs v5.7.0 and `gristlabs/grist-oss:1.7.21` — [docs_app](https://github.com/linagora/twake-workplace-docker/blob/main/docs_app/docker-compose.yml), [grist_app](https://github.com/linagora/twake-workplace-docker/blob/main/grist_app/docker-compose.yml)
- `linagora/onlyoffice-twake` (AGPL-3.0) builds ONLYOFFICE 9.4.0 with Google Analytics removed and a "Scribe" plugin added. It also publishes images based on Euro-Office 9.3.8 and ElixirOffice 0.9.6 — [onlyoffice-twake](https://github.com/linagora/onlyoffice-twake)
- Server integration is in cozy-stack: the client calls `GET /office/:id/open` and receives the editor parameters; the document server fetches the file and later calls back so the stack saves the result. Shared files open on the owner's instance — [cozy-stack office.md](https://github.com/cozy/cozy-stack/blob/master/docs/office.md)
- Twake Drive web embeds the editor using that response. Separate flags control touch-screen access, including a read-only mode for touch screens — [useConfig.jsx](https://github.com/linagora/twake-drive/blob/master/src/modules/views/OnlyOffice/useConfig.jsx), [helpers.js](https://github.com/linagora/twake-drive/blob/master/src/modules/views/OnlyOffice/helpers.js)
- Twake Drive Mobile is React Native/Expo, not Flutter. It builds the Drive web URL with a session code, opens it using `expo-web-browser`, and refreshes the file after closing. DOCX, XLSX, PPTX and ODF files are handled — [webEditor.ts](https://github.com/linagora/twake-drive-mobile/blob/main/src/viewer/webEditor.ts), [README](https://github.com/linagora/twake-drive-mobile)
- Linagora says ONLYOFFICE editing is offered on paid Twake Workplace plans — [Twake support](https://support.twake.app/work-with-online-office-files-onlyoffice/) **[snippet]**

**What comparable organisations chose**

| Organisation | Choice | Confidence |
|---|---|---|
| Nextcloud | Euro-Office shipped as "Nextcloud Office"; Collabora still supported by a maintained connector | Verified: [Euro-Office README](https://github.com/Euro-Office/DocumentServer), [richdocuments](https://github.com/nextcloud/richdocuments) |
| XWiki / CryptPad | Moved from ONLYOFFICE to Euro-Office in 2026 | Verified: [CHANGELOG](https://github.com/cryptpad/cryptpad/blob/main/CHANGELOG.md) |
| La Suite Drive (French state) | WOPI, "compatible with Collabora, OnlyOffice" | Verified: [README](https://github.com/suitenumerique/drive) |
| openDesk (German state, ZenDiS) | Collabora | **[snippet]**: [openDesk 1.0 post](https://www.opendesk.eu/en/blog/opendesk-1-0); 2026 component versions not confirmed |
| IONOS, Open-Xchange, Tuta, OpenProject | Listed as Euro-Office supporters; product use not verified | Verified listing only: [profile](https://github.com/Euro-Office/.github/blob/main/profile/README.md) |

### Inferences
- Every comparable organisation checked integrates one of the two engine families; none built its own editor or chose Univer.
- For a Flutter fork of Twake Mail, the closest precedent is Linagora's: a file service, a self-hosted ONLYOFFICE-compatible server, and a web editor opened with a short-lived session.
- The existence of a touch-screen read-only flag suggests Linagora treats phone editing as something to enable selectively.

### Gaps
- Which image Linagora runs in production is not stated. No licence file was found in twake-drive-mobile, so its code should not be reused without clarification.
- Proton and Infomaniak choices were not verified.

## 4. Are there production-quality open-source Flutter/Dart packages that edit DOCX, XLSX or PPTX?

### Takeaway
No package is proven for production. One new MIT package, `quds_office_editor`, claims native Flutter editors for all three, but it is under four months old, has essentially one author and documents no co-editing.

### Cited Findings

| Package | Version (published) | Licence | What it does | 30-day downloads / likes |
|---|---|---|---|---|
| [quds_office_editor](https://pub.dev/packages/quds_office_editor) | 1.6.1 (2026-11-10) | MIT | Word, Excel, PowerPoint and PDF editing drawn natively in Flutter | 806 / 9 |
| [quds_office_engine](https://pub.dev/packages/quds_office_engine) | 1.5.1 (2026-11-10) | MIT | Pure Dart DOCX/XLSX/PPTX engine | 2,012 / 6 |
| [excel](https://pub.dev/packages/excel) | 4.0.6 (2024-08-20) | MIT | Reads/writes XLSX; library, no editor UI | 454,474 / 1,246 |
| [sheetifye](https://pub.dev/packages/sheetifye) | 1.1.0 (2026-05-18) | MIT | Spreadsheet widget with XLSX/CSV and formulas | 152 / 5 |
| [worksheet](https://pub.dev/packages/worksheet) | 3.9.2 (2026-03-14) | MIT | Spreadsheet widget | 1,336 / 15 |
| [docx_viewer_plus](https://pub.dev/packages/docx_viewer_plus) | 1.1.4 (2026-07-29) | MIT | DOCX view/edit through a WebView | 195 / 5 |
| [fluent_editor](https://pub.dev/packages/fluent_editor) | 1.1.0 (2026-08-09) | MIT | Rich text, exports DOCX/ODT/PDF | 205 / 0 |
| [docx_creator](https://pub.dev/packages/docx_creator) | 2.0.0 (2026-11-30) | Unrecognised by pub.dev | Create/read/convert DOCX | 11,594 / 13 |
| [flutter_pptx](https://pub.dev/packages/flutter_pptx) | 0.1.3 (2023-10-14) | Apache-2.0 | Generates PPTX only | 154 / 32 |
| [flutter_office](https://pub.dev/packages/flutter_office) | 0.4.0 (2026-12-14) | MIT | Read-only preview of DOCX, XLSX, PPTX and others | 971 / 0 |
| [document_viewer_plus](https://pub.dev/packages/document_viewer_plus) | 0.14.1 (2026-12-28) | MIT | Read-only viewer, works offline | 2,159 / 0 |
| [syncfusion_flutter_xlsio](https://pub.dev/packages/syncfusion_flutter_xlsio) | 36.1.32 (2026-12-29) | Unrecognised by pub.dev | Creates Excel files | 86,684 / 406 |

- `quds_office_suite`: 6 GitHub stars; first commit 2026-09-06, latest visible commit 2026-10-20; nearly all commits by one author plus an AI coding agent. The author calls it "production-grade" — [repository](https://github.com/MohammedAsaadAsaad/quds_office_suite)
- Its pub.dev page tags Android and iOS, but the example instructions name only Linux, macOS, Windows and Chrome — [pub.dev](https://pub.dev/packages/quds_office_editor). A text search of its documentation found no mention of collaboration or multi-user editing — [repository](https://github.com/MohammedAsaadAsaad/quds_office_suite)
- Mature Flutter rich-text editors exist, but they are not Office file editors: flutter_quill 11.6.0 (MIT, 379,357 downloads in 30 days) — [flutter_quill](https://pub.dev/packages/flutter_quill); fleather 1.28.0 — [fleather](https://pub.dev/packages/fleather); appflowy_editor 6.2.0 (MPL-2.0/AGPL-3.0) — [appflowy_editor](https://pub.dev/packages/appflowy_editor)
- pub.dev searches for "onlyoffice" and "collabora" returned no obvious official editor SDK for either — [pub.dev search](https://pub.dev/packages?q=onlyoffice)

### Inferences
- Native packages are useful for fast offline preview, not as the editing foundation. `quds_office_editor` merits a small time-boxed trial only.
- Editing in the Flutter app will realistically be a WebView around a self-hosted editor.
- A single-user native editor beside a server editor risks conflicting saves and format loss.

### Gaps
- No package was run on a device; fidelity, touch editing and performance are unknown.
- Syncfusion's licence text was not read; pub.dev does not recognise it as open source.
