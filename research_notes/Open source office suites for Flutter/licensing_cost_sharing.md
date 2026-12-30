# Licensing, cost, server sizing and phone-number sharing (ONLYOFFICE, Collabora, Univer, plus Euro-Office)

State as of 30 December 2026. Evidence labels used below:
- **[read]** = the file itself was read directly (vendor GitHub repositories).
- **[snippet]** = the page host was blocked by the network policy (onlyoffice.com, collaboraonline.com, univer.ai, lwn.net) or was not opened; the fact comes from a search tool's extract of that page. Re-check before relying on it, especially prices.

Nothing here is legal advice. "Licence text" and "opinion" are separated where it matters.

## ONLYOFFICE Docs: what is free, what is paid, and what changed in 2026?

### Takeaway
Since 9.4 (May 2026) the free AGPL edition has no connection cap and the old "retain the original Product logo" term is gone. However, the free edition still opens documents **view-only in the mobile web editors**, which is decisive for a Flutter WebView. The paid route for a SaaS product is Developer Edition, roughly $9,000-10,000 per year for 250 connections at a reseller.

### Cited Findings
**Mobile editing (critical for this project)**
- [read] The current message in ONLYOFFICE's mobile editor is: "Using the free Community version, you can open documents for viewing only. To access mobile web editors, a commercial license is required." — [web-apps en.json](https://github.com/ONLYOFFICE/web-apps/blob/master/apps/documenteditor/mobile/locale/en.json)
- [read] The open repository hard-codes `EditorUIController.isSupportEditFeature = () => false` for the document, spreadsheet and presentation mobile editors — [patch.jsx](https://github.com/ONLYOFFICE/web-apps/blob/master/apps/documenteditor/mobile/src/lib/patch.jsx)
- [snippet] ONLYOFFICE help pages say the same: in the free Community version files open in viewing mode only — [iOS web overview](https://helpcenter.onlyoffice.com/mobile/ios/web/getting-started/overview), [Android web overview](https://helpcenter.onlyoffice.com/mobile/android/web/overview)

**Connection limit**
- [read] The 9.4.0 changelog lists "Removed the limitation of 20 simultaneously opened documents", "Removed dependency on RabbitMQ due to component consolidation" and "Removed dependency on databases due to component consolidation" — [CHANGELOG](https://github.com/ONLYOFFICE/DocumentServer/blob/master/CHANGELOG.md)
- [read] Code: `LICENSE_CONNECTIONS_OS = 0x7fffffff` (about 2.1 billion); the commit "Remove Community 20-connection limit" is dated 2026-05-06 — [constants.js](https://github.com/ONLYOFFICE/server/blob/master/Common/sources/constants.js)
- Many older pages, including ONLYOFFICE's own FAQ, still state "20". They are out of date for 9.4+ — [Enterprise FAQ (snippet)](https://helpcenter.onlyoffice.com/docs/faq/docs-enterprise.aspx); [Linuxiac on 9.4](https://linuxiac.com/onlyoffice-docs-9-4-removes-community-connection-limit/)
- [read] Newest tagged version found: v10.0.0 — [DocumentServer tags](https://github.com/ONLYOFFICE/DocumentServer/tags)

**Licence text**
- [read] Old source header (2024/25): "Pursuant to Section 7(b) of the License you must retain the original Product logo when distributing the program. Pursuant to Section 7(e) we decline to grant you any rights under trademark law for use of our trademarks." — [ONLYOFFICE/server history](https://github.com/ONLYOFFICE/server/commits/master/)
- [read] LICENSE was replaced on 2026-05-14 ("Update LICENSE with restructured AGPLv3 additional terms"). It no longer contains a logo-retention clause. Current terms — [server LICENSE.txt](https://github.com/ONLYOFFICE/server/blob/master/LICENSE.txt):
  1. "you must retain all applicable copyright notices, license notices, warranty disclaimers, and attribution or origin notices"
  2. Modified versions "must clearly indicate that they are based on the original ONLYOFFICE software developed by Ascensio System SIA", with prominent dated notices.
  3. UI notices, "clearly accessible and prominently visible", must let users "identify ONLYOFFICE as the original developer", understand that the version may be modified, and access the licence.
  4. "this License does not grant any rights to use the trademarks, service marks, trade names, logos, or branding of the Licensor."
  5. Icons, illustrations and documentation are CC BY-SA 4.0, not AGPL.
- [read] AGPL section 13: "if you modify the Program, your modified version must prominently offer all users interacting with it remotely through a computer network ... an opportunity to receive the Corresponding Source of your version" at no charge — [same file](https://github.com/ONLYOFFICE/server/blob/master/LICENSE.txt)
- [snippet] ONLYOFFICE's trademark guide: forks may not use ONLYOFFICE "as the name or primary identifier"; descriptive wording such as "based on ONLYOFFICE" is allowed — [ONLYOFFICE blog, May 2026](https://onlyoffice.com/blog/2026/05/onlyoffice-license-and-trademark-policy)

**White-labelling**
- [read] The open build ships with `branding: false`, `customization: false`, `advancedApi: false`, so logo and branding options in the API are off without a commercial build — [license.js](https://github.com/ONLYOFFICE/server/blob/master/Common/sources/license.js)
- [snippet] White label "is not included in ONLYOFFICE Docs Enterprise Edition"; SaaS and white label belong to Developer Edition — [ComponentSource licensing](https://www.componentsource.com/product/onlyoffice-docs-developer/licensing); [ONLYOFFICE Developer pricing](https://www.onlyoffice.com/developer-edition-prices)

**Prices [snippet, all need a fresh quote]**
- Enterprise: from $33 per connection per year, starting at 50 connections (about $1,650/year). Developer starts at 250 connections — [ONLYOFFICE pricing](https://www.onlyoffice.com/developer-edition-prices)
- Developer, one production server, one year: $9,795.10 (250 connections), $19,590.20 (500), $39,160.80 (1,000) — [ComponentSource prices](https://www.componentsource.com/product/onlyoffice-docs-developer/prices). Another extract of the same reseller gave $17,836 (500) and $35,672 (1,000) — [ComponentSource](https://www.componentsource.com/product/onlyoffice-docs-developer/prices?pf=new)
- A $3,500 figure also appears on the official page without a clear tier label. Do not quote it as the price — [ONLYOFFICE pricing](https://www.onlyoffice.com/developer-edition-prices)
- Connections are counted per open tab: one document opened by two users is two connections. Developer licences must be renewed yearly — [Developer FAQ](https://helpcenter.onlyoffice.com/docs/faq/developer.aspx); [ComponentSource](https://www.componentsource.com/product/onlyoffice-docs-developer/licensing)

**The 2026 dispute and Euro-Office**
- Nextcloud, IONOS and others launched Euro-Office, a fork of ONLYOFFICE. ONLYOFFICE alleged licence violations and suspended its Nextcloud partnership on 31 March 2026 — [heise](https://www.heise.de/en/news/Euro-Office-OnlyOffice-accuses-of-license-violations-11241334.html); [Basic Tutorials](https://basic-tutorials.com/news/onlyoffice-accuses-euro-office-of-license-violations-partnership-with-nextcloud-terminated/)
- Opinion: an FSF article treated the logo demand combined with a refusal of trademark rights as a removable "further restriction" — [LWN](https://lwn.net/Articles/1067771/); [Linuxiac](https://linuxiac.com/fsf-says-onlyoffice-cannot-use-agpl-to-restrict-forks/) [snippet]
- Nextcloud later added that ONLYOFFICE had sent a "constructive proposal" with licence changes and that it would align its headers — [Nextcloud](https://nextcloud.com/blog/euro-office-license-compliance-and-what-open-source-means/) [snippet]
- [read] Euro-Office's additional terms are now word-for-word identical to ONLYOFFICE's, and its README states it is based on ONLYOFFICE and not affiliated — [Euro-Office LICENSE](https://github.com/Euro-Office/DocumentServer/blob/main/LICENSE); [README](https://github.com/Euro-Office/DocumentServer)
- [read] Euro-Office sets `isSupportEditFeature = () => true` in all three mobile editors and ships the editor modules — [patch.jsx](https://github.com/Euro-Office/web-apps/blob/main/apps/documenteditor/mobile/src/lib/patch.jsx). Its connection constant is 99999 — [constants.js](https://github.com/Euro-Office/server/blob/main/Common/sources/constants.js)
- [snippet] Euro-Office announcement: "ONLYOFFICE disabled mobile web editing in Community Edition v5.5.0. We've removed the restriction". The search tool warned that two projects use this name, so the statement may not come from the Nextcloud/IONOS project. The code above does — [issue 3645](https://github.com/ONLYOFFICE/DocumentServer/issues/3645)
- [read] The README says signed production builds come from nextcloud-releases; Euro-Office's own builds are for "testing and contributing", and it "needs a platform such as Nextcloud that stores the files" — [README](https://github.com/Euro-Office/DocumentServer)

### Inferences
- ONLYOFFICE Community is not a usable free phone editor as shipped. Options: Euro-Office (free), Developer Edition (paid), or maintaining one's own AGPL patch.
- AGPL permits modifying the code, so re-enabling mobile editing is permitted by the licence text in principle, but one takes on a fork, source publication and the notice duties.
- Full white-labelling of the AGPL code (no mention of ONLYOFFICE) conflicts with terms 2 and 3. One's own name and logo plus a visible "based on ONLYOFFICE" notice appears to be what the text asks for.

### Gaps
- No evidence found of a lawsuit or a formal settlement. The matching licence text suggests the conflict eased; that is an inference.
- The Trademark Policy itself could not be opened.
- Euro-Office mobile editing was verified in source only, not run on a device. Its stable version status was not confirmed.

## Collabora Online: what is free, limits, trademark, price?

### Takeaway
The source is MPL-2.0 and self-builds may run without user limits, but Collabora's name and logos must be removed from custom builds. CODE is free and uncapped by default but Collabora does not recommend it for production.

### Cited Findings
- [read] "This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0." — [COPYING](https://github.com/CollaboraOnline/online/blob/main/COPYING). The README says "primarily" MPLv2 with some parts under other open licences — [mirror README](https://github.com/CollaboraOnline/online.mirror/blob/main/README.md)
- [read] Development moved from GitHub to Collabora's Gerrit; a read-only source mirror remains public and was updated 29 December 2026 — [README](https://github.com/CollaboraOnline/online); [mirror](https://github.com/CollaboraOnline/online.mirror)
- [read] Limits are build options. With no option set, `configure.ac` assigns 9999 connections and 9999 documents. The help text still says "Def: 20" and "Def: 10", which no longer matches the code — [configure.ac](https://github.com/CollaboraOnline/online.mirror/blob/main/configure.ac)
- [read] Optional home mode removes the welcome and feedback screens but "limits concurrent open connections to 20 and concurrent open documents to 10"; otherwise they "are unlimited" — [configure.ac](https://github.com/CollaboraOnline/online.mirror/blob/main/configure.ac)
- [read] Trademark: "The Collabora name and logos are not to be used except in accordance with the Trademark Policy and must be removed from custom builds." `--disable-branding` "builds an unbranded tree" and `--with-app-branding` takes one's own theme — [branding README](https://github.com/CollaboraOnline/online.mirror/blob/main/browser/branding/README.md); [configure.ac](https://github.com/CollaboraOnline/online.mirror/blob/main/configure.ac)
- [snippet] CODE has no document or connection limit in default mode, but no SLA or long-term support and is not recommended for business or production — [Collabora forum 2026](https://forum.collaboraonline.com/t/does-collabora-code-26-04-2-4-have-any-user-or-concurrent-connection-limits/5023); [CODE page](https://www.collaboraonline.com/code/)
- Price conflict [snippet]: €20.00 / $22.29 / £17.60 per user per year, 20-99 users — [Collabora test page](https://www.collaboraonline.com/test-home-page/), also [Capterra](https://www.capterra.com/p/10011676/Collabora-Online/pricing/); versus €3 per user per month — [Collabora pricing](https://www.collaboraoffice.com/pricing). Larger volumes are by quote.
- A "user" is someone with access to use the software, not a concurrent user — [Collabora subscriptions](https://www.collaboraoffice.com/subscriptions/) [snippet]

### Inferences
- MPL-2.0 is file-level copyleft: changes to MPL files must be shared when distributed. It has no AGPL-style network clause. This makes it the lightest obligation of the two full suites for a hosted service, though the browser-side JavaScript is delivered to users and so is likely "distributed".
- Per-named-user pricing fits a consumer app badly. Illustration: 100,000 registered users at €20/year would be €2 million/year at list price. A custom OEM or hosting quote would be essential.
- A self-built, rebranded Collabora is the clearest free path in licence terms, at the cost of a heavy C++ build and one's own security updates.

### Gaps
- No public OEM or hosting-provider price list was found.
- The Trademark Policy page could not be opened. Whether unmodified CODE images may be offered to consumers under Collabora's marks needs asking.

## Univer: free core versus paid Pro?

### Takeaway
The Apache-2.0 core is safe to ship commercially but leaves out ready-made real-time collaboration and Office file import/export. Those need the paid Server SDK, from $99/month.

### Cited Findings
- [read] The repository provides "Sheets and Docs editing capabilities" and engines under Apache-2.0, which "can be used in commercial applications". "Commercial Web SDK plugins, Server SDK, and commercial AI SDK extensions are distributed and licensed separately." — [Univer README](https://github.com/dream-num/univer/blob/dev/README.md)
- [snippet] Import/export, collaborative editing and live share require the Univer Server — [Univer docs](https://docs.univer.ai/guides/sheets/getting-started/pro)
- [snippet] Prices — [Univer pricing](https://univer.ai/pricing/):

| Tier | Price | Limits |
|---|---|---|
| Freemium | $0 | Development/testing, not commercial production; watermark; 3 collaborative connections; 10 clean exports/month |
| Business | from $99/month or $1,000/year | Starts at 25 collaborative connections and 5,000 exports/month; one instance per service |
| Enterprise | Custom | No licence limits; multi-instance scaling and failover |

- [snippet] SaaS use inside one's own application is allowed; reselling or sublicensing the SDK is not. One licence covers one main domain and its subdomains — [licence agreement](https://univer.ai/legal/license-agreement/)

### Inferences
- Univer suits a sheet-first product. The $99 entry price covers only 25 simultaneous collaborators, so a consumer app would soon need higher capacity or Enterprise.

### Gaps
- Price at 250 or 1,000 connections was not found. Slides coverage in the open packages was not confirmed.

## Are these compatible with an AGPL-3.0 Flutter app using a WebView?

### Takeaway
No blocker is visible in the licence texts, but whether app and editor count as one work is a legal judgement. Because the app is already AGPL-3.0, the ONLYOFFICE/Euro-Office combination carries less risk than it would for a proprietary app.

### Cited Findings
- [read] The project's own LICENSE file is AGPL v3 — `/home/user/mobile-app/LICENSE`
- FSF guidance (opinion, not licence text): "Pipes, sockets and command-line arguments are communication mechanisms normally used between two separate programs", but communication that is "intimate enough, exchanging complex internal data structures" could make them one program — [GNU GPL FAQ](https://www.gnu.org/licenses/gpl-faq.html)
- [read] AGPL section 13's source-offer duty is triggered by "if you modify the Program" — [LICENSE.txt](https://github.com/ONLYOFFICE/server/blob/master/LICENSE.txt)

### Inferences
| Editor | Licence text says | Our reading (get counsel) |
|---|---|---|
| ONLYOFFICE / Euro-Office, AGPL | Share source of modified versions with network users; keep notices | Same licence family as the app. Publish the modified editor source and show an About notice |
| ONLYOFFICE Developer, commercial | Contract terms | Must be a separate service. Do not bundle its proprietary code into the AGPL app |
| Collabora, MPL-2.0 | File-level sharing; trademark removal | Low friction |
| Univer core, Apache-2.0 | Notice and patent terms | One-way compatible with (A)GPLv3 per common FSF position |
| Univer Pro, proprietary | Contract terms | Loading it from a server in a WebView is less risky than bundling it in the app; still a legal question |

### Gaps
- No court ruling or authoritative statement on the exact WebView pattern was found. App-store distribution of AGPL apps was outside this scope.

## What must be run, and what does it cost on Hetzner?

### Takeaway
A pilot fits on one small server with either suite. Current free ONLYOFFICE no longer needs PostgreSQL or RabbitMQ. All options also need one's own file storage and permission service.

### Cited Findings
| Product | Official guidance | Extra services |
|---|---|---|
| ONLYOFFICE | Minimum 2 cores at 2 GHz, 4 GB RAM, 2 GB swap — [Docker README](https://github.com/ONLYOFFICE/Docker-DocumentServer) [read]. 100-200 users: 2 cores, 4 GB; 200-400: 4 cores, 4 GB; above 400: cluster — [help centre](https://helpcenter.onlyoffice.com/docs/installation/docs-community-sys-reqs-windows.aspx) [snippet] | Free edition 9.4+: no database or RabbitMQ. Enterprise/Developer images bundle PostgreSQL, RabbitMQ and Redis [read] |
| Collabora | 1 GB plus 50 MB RAM per concurrent user; 10 users per CPU thread — [FAQ](https://www.collaboraonline.com/faqs/) [snippet]; an older PDF says 15 per thread — [2024 documentation](https://mautic.collaboraoffice.com/asset/60:collabora-online-technical-information-pdf) [snippet]. About 100 kbit/s per user | None of the three named in the guidance seen; the Helm proxy pins each document to one pod — [values.yaml](https://github.com/CollaboraOnline/online/blob/main/kubernetes/helm/collabora-online/values.yaml) [read] |
| Univer Server | Minimum 1 core, 2 GB; at 250 connections 4 cores/8 GB for each of two services; 500: 8 cores/16 GB for collaboration — [capacity guide](https://docs.univer.ai/guides/pro/deploy/capacity) [snippet] | MySQL 8+ or PostgreSQL 13+, and Redis 5+ |

- ONLYOFFICE's own load test: 9.0.4 Enterprise on 4 cores/8 GB handled up to 1,600 connections. A single vendor test, not a guarantee — [Docker requirements](https://helpcenter.onlyoffice.com/docs/installation/community/docker/sys-reqs) [snippet]
- Collabora counts a viewer as one tenth of an editor — [2024 documentation](https://mautic.collaboraoffice.com/asset/60:collabora-online-technical-information-pdf) [snippet]
- Hetzner prices rose twice in 2026 (1 April, 15 June). Net monthly prices from third-party trackers: CX33 (4 vCPU/8 GB) €8.49; CPX32 (4/8) €35.49; CCX23 (4 dedicated/16 GB) €85.99, one listing says €72.99 — [Northflank](https://northflank.com/blog/hetzner-cloud-server-price-increases), [cloudtally](https://cloudtally.eu/hetzner-cloud-prices)
- Hetzner cut CPX and CCX prices 15% in Helsinki for new orders from 10 November 2026 — [Hetzner](https://www.hetzner.com/pressroom/price-reduction-cloud-servers-in-helsinki-now-15-percent-cheaper/)

### Inferences
Our arithmetic, servers only, no storage, backup, spare capacity or VAT:

| Concurrent editors | Collabora by its FAQ rule | ONLYOFFICE by its user table |
|---|---|---|
| 40 | 4 threads, 3 GB: one CX33, about €8.49 | one CX33, about €8.49 |
| 200 | 20 threads, 11 GB: about five CX33, €42 | one CX33 fits the table, about €8.49; use two for failover |
| 1,000 | 100 threads, 51 GB: about 25 CX33, €212 | cluster; vendor asks to be contacted |

- CX is shared CPU. On dedicated CCX23 the same Collabora thread counts cost about ten times more (200 users: about €430), so load-test before choosing.
- Concurrent editors are a small share of registered users; that share is unknown for this product.

### Gaps
- Exact Hetzner list prices could not be confirmed on Hetzner's page. Euro-Office publishes no sizing data that we found; whether it dropped its database and RabbitMQ was not checked.

## How should sharing by phone number work?

### Takeaway
Neither Google Drive nor OneDrive help pages found document sharing to a phone number as an identity; both use email accounts plus links. Phone-based sharing would be a real difference, but the app must build it itself, with protection against number harvesting and recycled numbers.

### Cited Findings
**Google and Microsoft [snippet]**
- Google "Restricted" means only people given access can open; "Anyone with the link" needs no sign-in — [Drive Help](https://support.google.com/drive/answer/2494822?hl=en&co=GENIE.Platform%3DDesktop)
- Google Workspace visitor sharing: a person without a Google account gets an email invitation and a PIN; access lasts 7 days per verification, and an admin must allow it — [Visitor sharing](https://support.google.com/drive/answer/9195194?hl=en)
- Microsoft "Specific people" links do not work if forwarded; recipients without an account verify with a one-time code sent by email — [Microsoft Support](https://support.microsoft.com/en-us/sharepoint/lists/sharepoint-sharing-and-permissions/external-or-guest-sharing-in-onedrive-sharepoint-and-lists)
- From October 2026 Microsoft is retiring SharePoint's own one-time-code login for commercial tenants in favour of Entra B2B guests — [Microsoft Learn](https://learn.microsoft.com/en-us/sharepoint/sharepoint-azureb2b-integration)
- OneDrive mobile offers sharing by email, link or other apps, so SMS only carries a link — [OneDrive on Android and iOS](https://support.microsoft.com/en-us/onedrive/use-onedrive-on-android-and-ios-devices)

**Security**
- Researchers probed over 100 million phone numbers per hour through WhatsApp contact discovery without effective rate limiting; it was fixed afterwards — [Gegenhuber et al.](https://arxiv.org/abs/2511.20252)
- An earlier study showed large-scale crawling is practical on several messengers, hashing included — [NDSS 2021](https://www.ndss-symposium.org/wp-content/uploads/ndss2021_1C-3_23159_paper.pdf)
- Recycled numbers: of 259 numbers available to new subscribers at two US carriers, 171 were still tied to accounts at popular sites and 100 to leaked credentials — [Princeton](https://collaborate.princeton.edu/en/publications/security-and-privacy-risks-of-number-recycling-at-mobile-carriers/)

### Inferences
Suggested design (our recommendation, not sourced):
- Grant access to an internal account ID, not to the phone string. When a number changes hands, old grants must not follow it.
- For non-users, store a pending invitation: expiring, single-use, claimable only after SMS verification of that exact number. Do not reveal document titles in the SMS.
- Give the same response whether or not a number is registered, or restrict lookup to mutual contacts. Rate-limit per account, device and IP. Do not rely on hashing numbers.
- Default to named people. Make "anyone with the link" an explicit choice with expiry and revocation, and keep an access list the owner can see.
- Re-verify after long inactivity, and add a second factor for sensitive documents.
- Use short-lived signed tokens for the editor; never put the phone number in URLs.

### Gaps
- No Google page explicitly states that phone numbers are unsupported; this rests on none being found.
- Privacy-law duties for uploaded address books (for example GDPR) were not researched.
