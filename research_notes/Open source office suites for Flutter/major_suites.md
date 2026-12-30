# Major self-hostable open source office suites (ONLYOFFICE, Euro-Office, Collabora Online / LibreOffice)

State as of 30 December 2026. Evidence labels used below:
- **[repo]** = read directly in the project's own source repository, tag or release page (strongest).
- **[vendor]** = statement by the maker about itself (treat as marketing or a claim).
- **[snippet]** = seen only as a search-result summary, because the site was blocked by the network policy. Not opened and read in full.

Blocked, so not read directly: onlyoffice.com, collaboraonline.com, nextcloud.com, heise.de, rapid7.com, techaeris.com, linuxiac.com, interoperable-europe.ec.europa.eu.

## 1. What is each suite: latest version, maintainer, licence, architecture?

### Takeaway
There are really two engines. ONLYOFFICE and its fork Euro-Office share one that lays out and edits documents in the client (JavaScript). Collabora Online runs the LibreOffice-derived engine on the server and sends the result to the browser. All three are actively maintained in December 2026.

### Cited Findings

| | ONLYOFFICE Docs | Euro-Office | Collabora Online |
|---|---|---|---|
| Latest free version | 10.0.0 (12 Oct 2026) | 9.3.10 (19 Dec 2026) | 26.04.7-1 source tag (16 Dec 2026) |
| Latest paid version | 10.0.5 (15 Dec 2026) [snippet] | Nextcloud-signed build, same 9.3.10 | Subscription builds of the 26.04 line |
| Maintainer | Ascensio System SIA (Riga, Latvia) | Nextcloud, IONOS and partners | Collabora Productivity |
| Licence | AGPL-3.0 plus Section 7 terms | AGPL-3.0 plus same terms | Primarily MPL-2.0 |
| Where layout happens | Client | Client | Server |

ONLYOFFICE
- Free tags on GitHub stop at v10.0.0; 9.4.0 was 19 May, 9.3.0 was 24 Feb [repo] — [Releases](https://github.com/ONLYOFFICE/DocumentServer/releases)
- 10.0.5 was published 15 Dec 2026 with 570 bug fixes, 292 of them security fixes, and 40+ interface languages [vendor, snippet] — [ONLYOFFICE blog](https://www.onlyoffice.com/blog/2026/12/onlyoffice-docs-10-0-5)
- 10.0 highlights: about 50 features, 1,000+ bug fixes, faster spreadsheets, slide export to GIF/video. In the open source version, AI tools are installed separately [vendor, repo README] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)
- `sdkjs` is the JavaScript SDK for client-side interaction; `core` does format conversion on the server [repo] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)

Euro-Office (the fork exists)
- Fork of ONLYOFFICE; not a standalone product: the host platform must supply storage, navigation, permissions and sharing. Supporters listed: Abilian, BTactic, EuroStack, IONOS, Nextcloud, Office.EU, Open-Xchange, OpenProject, Soverin, Tuta, XWiki [repo] — [Project profile](https://github.com/Euro-Office)
- Two builds from one source: "Nextcloud Office" (signed, described as for production use, paid support available) and "Euro-Office" (unsigned, described as for testing and contributing) [repo] — [Project profile](https://github.com/Euro-Office); [Signed releases](https://github.com/nextcloud-releases/Office-DocumentServer/releases)
- First stable release 9 June 2026, alongside Nextcloud Hub 26 Spring [snippet] — [Nextcloud press release](https://nextcloud.com/blog/press_releases/nextcloud-hub-26-spring-delivers-new-office-experience-lighter-ui-and-and-a-new-governance-tool/)
- Forked from ONLYOFFICE 9.3.1 on 5 March 2026 [snippet, reporting Cybernews] — [mezha.ua](https://mezha.ua/en/news/european-open-source-alternative-to-google-docs-vulnerable-to-russian-modifications-cybernews-312151/amp/)
- Its engineering notes describe `sdkjs` as holding the "document model, layout and editing logic" [repo] — [MobileEditors](https://github.com/Euro-Office/MobileEditors)
- Governance is still informal: a steering committee is planned; until then "who codes, decides" [repo] — [Project profile](https://github.com/Euro-Office)

Collabora Online
- CODE 26.04 (free development edition) arrived June 2026; the supported 26.04 followed in July [snippet] — [CODE 26.04](https://www.collaboraonline.com/blog/code-26-04-release/); [It's FOSS](https://itsfoss.com/news/collabora-online-26-04/)
- Active source development moved to Collabora's own Gerrit; GitHub is now for issues and release artifacts, with a read-only source mirror [repo] — [Online README](https://github.com/CollaboraOnline/online); [Mirror](https://github.com/CollaboraOnline/online.mirror)
- `kit` processes "live in their own chroot and render documents" on the server; `browser` is the client-side JavaScript [repo] — [Mirror README](https://github.com/CollaboraOnline/online.mirror)
- Newest tag `cp-26.04.7-1`, commit dated 16 Dec 2026 [repo] — [Mirror tags](https://github.com/CollaboraOnline/online.mirror/tags)
- Client-side vector rendering is being worked on, per developer status reports; not confirmed as shipped [snippet] — [Collabora forum](https://forum.collaboraonline.com/t/status-report-consultancy-team-week-31-2026/4917)

LibreOffice
- Desktop: newest 26.8 tag is 26.8.4.1; 27.2 is at release-candidate stage (27.2.0.1) [repo] — [LibreOffice core tags](https://github.com/LibreOffice/core/tags)
- LibreOffice Online: The Document Foundation reopened the project in February 2026 but will not offer hosting or enterprise support. Collabora publicly objected [snippet] — [The Register](https://www.theregister.com/2026/03/02/libreoffice_online_deatticized/); [LWN](https://lwn.net/Articles/1060087/)

### Inferences
- Client-side layout uses less server CPU and memory per user, but more phone memory. Server-side layout is the reverse and depends more on network latency. This follows from the architecture; no independent benchmark was found.
- LibreOffice Online is not a production candidate today: it is a restart that depends on volunteers.
- Beyond these two engine families, this research did not find another open source suite with full Word, Excel and PowerPoint-class editing. That search was limited. CryptPad is not a third engine: its office apps moved from ONLYOFFICE to Euro-Office in release 2026.10.0 — [CryptPad changelog](https://github.com/cryptpad/cryptpad/blob/main/CHANGELOG.md)

### Gaps
- No users-per-CPU or RAM-per-document figures from an independent source.
- The exact date of the July 2026 Collabora enterprise release was not verified.

## 2. Mobile editing: what does the free edition allow on phones?

### Takeaway
This is the deciding difference. ONLYOFFICE Community is view-only on phones and mobile web editing is paid. Euro-Office and Collabora both allow phone-browser editing for free. Euro-Office's mobile editing code was largely rewritten only in December 2026, so it needs hands-on testing.

### Cited Findings

ONLYOFFICE
- The edition table shows "Mobile web editors": Community **no**, Enterprise yes, Developer yes [repo] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)
- The open source code confirms it: `isSupportEditFeature` returns `false` in the mobile document, spreadsheet and presentation editors, and the edit permission is computed from that flag [repo] — [Spreadsheet patch.jsx](https://github.com/ONLYOFFICE/web-apps/blob/master/apps/spreadsheeteditor/mobile/src/lib/patch.jsx); [appOptions.js](https://github.com/ONLYOFFICE/web-apps/blob/master/apps/spreadsheeteditor/mobile/src/store/appOptions.js)
- ONLYOFFICE's help centre says the same: in the free Community version, files open in viewing mode only [vendor, snippet] — [Help centre](https://helpcenter.onlyoffice.com/mobile/android/mobile-web-editors/overview.aspx)
- The restriction dates from Community version 5.5.0, reported March 2020 [snippet] — [Nextcloud forum](https://help.nextcloud.com/t/onlyoffice-removed-web-mobile-editing-from-version-5-5-0-of-community-document-server/74360)
- Lifting the 20-connection cap in 9.4 did not lift the mobile restriction: the 10.0 Readme still lists it as paid [repo] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)
- Free native iOS and Android apps exist [vendor] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md). Euro-Office says those apps have extensive proprietary sections and are "just wrappers" (a competitor's claim) — [Euro-Office profile](https://github.com/Euro-Office)

Euro-Office
- `isSupportEditFeature` returns `true` for documents, spreadsheets and presentations. Checked in the web-apps versions pinned by 9.3.6, 9.3.8, 9.3.9 and 9.3.10 [repo] — [Document patch.jsx](https://github.com/Euro-Office/web-apps/blob/main/apps/documenteditor/mobile/src/lib/patch.jsx)
- New mobile editing modules for the document and spreadsheet editors were committed on 4 Dec 2026, with many mobile bug fixes the same day; releases from 9.3.9 (17 Dec) include them [repo] — [web-apps commits](https://github.com/Euro-Office/web-apps/commits/main/apps/documenteditor/mobile/src/lib); [9.3.9](https://github.com/Euro-Office/DocumentServer/releases)
- 9.3.6 notes: documents stay editable on mobile when `forceView=false`. 9.3.8 fixed a mobile crash in Ukrainian and Polish locales. 9.3.9 fixed toolbar spacing when embedded [repo] — [Releases](https://github.com/Euro-Office/DocumentServer/releases)
- Native mobile app: "early development". Android editors open, edit, save and co-edit all three types plus PDF; iOS editors "not started" [repo] — [MobileEditors](https://github.com/Euro-Office/MobileEditors)
- The only app release found is 0.1.0-alpha.1 (29 Oct), signed with a temporary key [repo] — [MobileEditors releases](https://github.com/Euro-Office/MobileEditors/releases)

Collabora
- On phone and tablet layouts, a document opens read-only first and an edit button switches to editing. No edition or licence check appears in that permission code [repo] — [Permission.js](https://github.com/CollaboraOnline/online.mirror/blob/main/browser/src/control/Permission.js)
- The browser client contains dedicated mobile interface parts (top bar, bottom bar, mobile wizard) [repo] — [Mirror](https://github.com/CollaboraOnline/online.mirror/tree/main/browser/src/control)
- Collabora Office apps for Android and iOS are built from the same public repository [repo] — [Android build](https://github.com/CollaboraOnline/online.mirror/blob/main/android/README.md); [iOS build](https://github.com/CollaboraOnline/online.mirror/blob/main/ios/README.md)
- One user reported the Android app loading forever against Collabora Online 26.04.1.4 while the browser worked (June 2026, single anecdote) [snippet] — [Nextcloud forum](https://help.nextcloud.com/t/mobile-app-no-longer-opening-collabora-office-android/245919.md)

### Inferences
- For a phone-first consumer app, ONLYOFFICE Community fails the main requirement. The options are a paid ONLYOFFICE Developer licence (the edition aimed at people embedding editors in their own app), Euro-Office, or Collabora.
- None of the three was found to offer a Flutter-native editor. The practical route is the mobile web editor inside a WebView.
- ONLYOFFICE's code is AGPL, so the restriction can legally be patched out, but that means owning a private fork. Euro-Office is effectively that fork, maintained by others.

### Gaps
- No independent hands-on review of phone editing quality was found for any of them. Test on real mid-range Android and iOS devices, inside a WebView.
- WebView-specific behaviour (keyboard, clipboard, file upload) was not verified.

## 3. Community edition limits and what changed in 2025-2026

### Takeaway
Connection caps are no longer the main issue: ONLYOFFICE dropped its cap in 9.4 (May 2026), and none is in force in Euro-Office's or Collabora's source defaults. What the free ONLYOFFICE edition now lacks is mobile editing, clustering and, importantly, timely security fixes.

### Cited Findings

ONLYOFFICE Community
- 9.4.0 "removed the limitation of 20 simultaneously opened documents", merged the server into a single process and dropped RabbitMQ [repo] — [Changelog](https://github.com/ONLYOFFICE/DocumentServer/blob/master/CHANGELOG.md)
- The open source connection limit is now set to the maximum 32-bit number [repo] — [constants.js](https://github.com/ONLYOFFICE/server/blob/master/Common/sources/constants.js)
- The Readme still describes Community as "for non-critical use", with a **recommended** maximum of 20 users [vendor, repo] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)
- Not in Community: mobile web editors, web Admin Panel, clustering, disaster recovery, multi-tenancy, live viewer, built-in AI tools, Automation API, White Label, "priority security and stability fixes". White Label is Developer edition only, on request [repo] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)
- **Security lag:** 10.0.5 is available for Enterprise and Developer; Community is due to get the same work in 10.1 next year [snippet, single secondary source] — [TechAeris](https://techaeris.com/2026/12/16/onlyoffice-docs-10-0-5/). This is consistent with GitHub, where no tag later than v10.0.0 exists [repo] — [Tags](https://github.com/ONLYOFFICE/DocumentServer/tags)
- 10.0 upgrade changes: JWT on by default, WOPI hosts must be listed explicitly, DEB/RPM port is now 8083 [repo] — [Changelog](https://github.com/ONLYOFFICE/DocumentServer/blob/master/CHANGELOG.md)

Euro-Office
- Connection and user limits are both set to 99,999 in source [repo] — [constants.js](https://github.com/Euro-Office/server/blob/main/Common/sources/constants.js)

Collabora
- Source builds default to 9,999 connections and 9,999 documents [repo] — [configure.ac](https://github.com/CollaboraOnline/online.mirror/blob/main/configure.ac)
- Collabora describes CODE as the development version, used mainly for testing. The supported edition is a per-user yearly subscription with an SLA and long-term support [vendor, snippet] — [Collabora FAQ](https://www.collaboraonline.com/faqs/)
- Published prices conflict between sources: about 18.82 euros per user per year on Capterra, $19.90 on TrustRadius, and 21 to 24 on Collabora's regional pages; enterprise is by quote [snippet] — [Capterra](https://www.capterra.com/p/10011676/Collabora-Online/pricing/); [TrustRadius](https://www.trustradius.com/products/collabora/pricing); [Collabora](https://www.collaboraonline.com/subscriptions/)

### Inferences
- Per-user yearly pricing is hard to fit to a free consumer app: at about 20 euros a year, 10,000 users would be about 200,000 euros at list price, before volume discounts.
- Clustering is a paid add-on in ONLYOFFICE. A single-process Community server can be split by routing each document to one server, but that has to be built and tested by the integrator.

### Gaps
- Whether the prebuilt CODE image uses the same 9,999 limits was not verified; only the source defaults were read.
- Current ONLYOFFICE Developer edition pricing could not be read (site blocked).

## 4. Capability versus Google Workspace and Microsoft 365

### Takeaway
All three cover everyday documents, spreadsheets and slides with real-time co-editing and comments. No independent 2026 fidelity benchmark was found, so claims of "full compatibility" are vendor claims. The clearest gaps against Google and Microsoft are phone polish, offline use in the browser, and AI, plus the file, sharing and account layer that must be built around the editor.

### Cited Findings

| Capability | ONLYOFFICE Community | Euro-Office | Collabora Online |
|---|---|---|---|
| Documents, sheets, slides | Yes | Yes | Yes |
| Main file orientation | DOCX/XLSX/PPTX | Same engine | ODF-based engine, also opens DOCX/XLSX/PPTX |
| Real-time co-editing | Yes | Yes | Yes |
| Comments, track changes | Yes | Same engine | Yes |
| Phone web editing, free | **No** | Yes (new) | Yes |
| Offline | Desktop/mobile apps | Desktop app; Android alpha | Desktop/mobile apps |

- All ONLYOFFICE editions include co-editing, comments, chat, track changes, version history, comparison, plugins and macros [vendor, repo] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)
- ONLYOFFICE claims to be "fully compatible" with DOCX, XLSX and PPTX [vendor marketing] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)
- Euro-Office handles DOCX, PPTX, XLSX, PDF, ODT, ODS and ODP with real-time co-editing [repo] — [Profile](https://github.com/Euro-Office)
- WPS, a competitor to both, rates ONLYOFFICE's DOCX/XLSX fidelity as very close to Microsoft's, and says complex layouts can shift in LibreOffice [competitor blog, snippet] — [WPS](https://www.wps.com/blog/onlyoffice-vs-libreoffice/)
- TechRepublic advises a compatibility pilot for both before replacing Microsoft Office in critical work [snippet] — [TechRepublic](https://www.techrepublic.com/article/news-libreoffice-vs-onlyoffice-business/)
- CODE 26.04 added optional AI tools in all three editors, document comparison in Writer, new Calc functions, and "present to all" in Impress [snippet] — [It's FOSS](https://itsfoss.com/news/collabora-code-26-04/); [Foss Force](https://fossforce.com/2026/06/collabora-code-26-04-ai-better-collab-in-a-bid-to-stay-ahead/)
- Offline: ONLYOFFICE points users to its desktop editors for offline work [vendor] — [Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md). Collabora's mobile apps edit locally with no server, per a 2020 Collabora presentation [vendor, snippet] — [Slides](https://www.libreoffice.org/assets/libocon2020/Slides/Collabora-Office-on-iOS-Fall-2020-Update.pdf)
- Collabora has an in-browser (WASM) build in its repository, but its notes call building for WASM "still a bit immature" [repo] — [wasm README](https://github.com/CollaboraOnline/online.mirror/blob/main/wasm/README)
- Euro-Office desktop app for Windows, macOS and Linux was announced with Nextcloud Hub 26 Summer [snippet] — [Computerworld](https://www.computerworld.com/?p=4221689)

### Inferences
- For users who mostly exchange Office files, the ONLYOFFICE/Euro-Office engine is probably the better fit because it is built around those formats. This is a reasoned expectation supported only by vendor and competitor statements, not by a benchmark.
- For ODF files, Collabora is the natural fit.
- None of these supplies accounts, file storage, sharing links or phone-number contacts. Those would be the app's own work, connected through WOPI or the editor API.

### Gaps
- No independent 2026 test of DOCX/XLSX/PPTX fidelity, large spreadsheets, pivot tables or macros was found. A test set of 30 to 50 real files opened in each editor would settle this cheaply.
- No verified feature-by-feature gap list against Google or Microsoft was found.

## 5. Deployments, disputes and security

### Takeaway
Collabora has the clearest public-sector footing through Germany's openDesk. Euro-Office has major European backers but only about six months of releases. The licence fight between ONLYOFFICE and Euro-Office appears to have cooled after ONLYOFFICE changed its terms, but no formal settlement was confirmed. All three had serious security issues in 2026, so fast patching is a requirement.

### Cited Findings

Deployments
- openDesk, the German public-sector suite, uses Collabora as its online office component [snippet] — [Cybernews](https://cybernews.com/tech/opendesk-private-sector/)
- The German armed forces' IT provider BWI signed a framework agreement for openDesk (2025) [snippet] — [EU OSOR](https://interoperable-europe.ec.europa.eu/collection/open-source-observatory-osor/news/bwibundeswehr-chooses-open-source-adopting-opendesk)
- Schleswig-Holstein: about 80% of roughly 30,000 workstations moved to LibreOffice, which is desktop use, not Collabora Online [snippet] — [BornCity](https://borncity.com/news/libreoffice-in-schleswig-holstein-fast-80-prozent-der-arbeitsplaetze-umgestellt/)
- Euro-Office is offered in Nextcloud Hub since 26 Spring, alongside Collabora, not as its sole replacement [snippet] — [Computerwoche](https://www.computerwoche.de/article/4183486/euro-office-wird-teil-von-nextcloud-hub.html)
- CryptPad switched its office apps to Euro-Office in 2026.10.0 [repo] — [Changelog](https://github.com/cryptpad/cryptpad/blob/main/CHANGELOG.md)

ONLYOFFICE versus Euro-Office
- March 2026: ONLYOFFICE accused Euro-Office of breaching its licence by dropping required branding, and ended its Nextcloud partnership [snippet] — [ONLYOFFICE](https://onlyoffice.com/blog/2026/03/onlyoffice-flags-license-violations-in-euro-office-project-by-nextcloud-and-ionos); [AlternativeTo](https://alternativeto.net/news/2026/4/onlyoffice-ends-its-partnership-with-nextcloud-over-new-unauthorized-euro-office-fork/)
- April 2026: the Free Software Foundation sided against ONLYOFFICE's logo clause, saying licensees may remove "further restrictions" [snippet] — [Slashdot, linking fsf.org](https://tech.slashdot.org/story/26/04/18/0417208/); [LWN](https://lwn.net/Articles/1067771/)
- August 2026: Nextcloud's post was updated on 18 August to say ONLYOFFICE had shared a proposal along with licence changes on GitHub, and that Euro-Office would match the new licence [snippet] — [Nextcloud](https://nextcloud.com/blog/euro-office-license-compliance-and-what-open-source-means/)
- The current ONLYOFFICE licence text no longer demands keeping the logo. It requires retained notices, a visible notice naming ONLYOFFICE as original developer, notice of modification, and grants no trademark rights [repo] — [LICENSE](https://github.com/ONLYOFFICE/DocumentServer/blob/master/LICENSE). Euro-Office ships the same style of terms [repo] — [LICENSE](https://github.com/Euro-Office/DocumentServer/blob/main/LICENSE)

Russia question
- Euro-Office says ONLYOFFICE is a Russian company with nearly all developers in Russia [competitor claim] — [Profile](https://github.com/Euro-Office)
- ONLYOFFICE says it separated from its Russian partner R7-Office in 2023 and fully left the Russian market [vendor, snippet] — [ONLYOFFICE](https://onlyoffice.com/blog/2026/04/onlyfacts-about-onlyoffice)
- Cybernews reported that Euro-Office still contains thousands of code matches with ONLYOFFICE, including changes linked to Moscow-timezone developers [snippet] — [mezha.ua](https://mezha.ua/en/news/european-open-source-alternative-to-google-docs-vulnerable-to-russian-modifications-cybernews-312151/amp/)

Security in 2026
- ONLYOFFICE: versions before 10.0 are affected by CVE-2026-110385, a remote code execution flaw rated 8.7 High by one source and 6.5 by another [snippet, conflicting] — [INCIBE](https://www.incibe.es/en/incibe-cert/early-warning/vulnerabilities/cve-2026-110385); [Rapid7](https://www.rapid7.com/blog/post/ve-from-view-only-access-to-container-root-five-vulnerabilities-in-onlyoffice-docs-fixed/). The 10.0.0 changelog lists that fix and dozens more [repo] — [Changelog](https://github.com/ONLYOFFICE/DocumentServer/blob/master/CHANGELOG.md)
- CVE-2026-142119, on CISA's exploited list since 15 Dec 2026, is in ONLYOFFICE Workspace/Community Server, not Docs [snippet] — [WZ-IT](https://wz-it.com/en/blog/onlyoffice-vulnerabilities-nextcloud-affected-docs-workspace-cve-2026-142119/)
- Euro-Office: its server repository shows a batch of WOPI and token hardening commits on 8 and 17 December, similar in subject to ONLYOFFICE's 10.0 fixes [repo] — [Server commits](https://github.com/Euro-Office/server/commits/main). One write-up says it began pulling in the upstream fixes on 7 December [snippet] — [WZ-IT](https://wz-it.com/en/blog/onlyoffice-vulnerabilities-nextcloud-affected-docs-workspace-cve-2026-142119/)
- Collabora: critical CVE-2026-110447 (9.2) hit only the built-in CODE app for Nextcloud. "Standalone Collabora Online servers are not affected" [repo] — [Advisory](https://github.com/CollaboraOnline/online/security/advisories/GHSA-g3vx-3m76-fghh). It was exploited in the wild [snippet] — [BleepingComputer](https://www.bleepingcomputer.com/news/security/hackers-exploit-collabora-rce-flaw-to-backdoor-nextcloud-servers/amp/)
- Collabora published eight advisories in 2026 through 20 November on the first advisories page, including a High one on unauthenticated conversion running macros [repo] — [Advisories](https://github.com/CollaboraOnline/online/security/advisories)
- Collabora has a written policy: disclosure within 30 days of a fix, and security support for 24.04, 25.04 and 26.04 [repo] — [SECURITY.md](https://github.com/CollaboraOnline/online.mirror/blob/main/SECURITY.md)

### Inferences
- Collabora is the most transparent on security of the three. ONLYOFFICE Community is the weakest position, because paid customers currently have fixes that free users do not.
- Licence fit: MPL-2.0 (Collabora) is the lighter obligation. AGPL-3.0 (ONLYOFFICE, Euro-Office) requires offering users the source of any modified editor server, and the visible attribution rules limit full white-labelling. Take legal advice before shipping.
- Shortlist for a phone-first, self-hosted consumer app: prototype **Euro-Office** and **Collabora** side by side. Euro-Office wins on likely Office-format fit and lower server load; Collabora wins on maturity, licence and security process. Keep ONLYOFFICE Developer edition as the paid fallback.
- If the integration is written against WOPI, which both ONLYOFFICE-family servers and Collabora support, switching editors later should be much cheaper.

### Gaps
- Not confirmed: whether Euro-Office 9.3.10 fixes CVE-2026-110385, CVE-2026-110652 and the 292 issues fixed in ONLYOFFICE 10.0.5. Ask the project before going live.
- No court ruling or signed settlement between ONLYOFFICE and Nextcloud was found.
- No verified seat counts for openDesk, Collabora Online or Euro-Office, and no named large ONLYOFFICE government deployment was verified.
