# Choose Collabora, keep Euro-Office ready

**NumberInbox should build its documents, spreadsheets and presentations on Collabora Online, and keep Euro-Office as the fallback.** Collabora Online is based on LibreOffice. It covers all three file types with live co-editing, allows phone editing in its free source code, has the lighter licence, and includes settings for AI assistance. Test it with CODE, Collabora's free ready-made build, then launch on your own build of the same source. Euro-Office, a 2026 fork (an independently maintained copy) of ONLYOFFICE, should cost less to run and is probably better with Microsoft files, but it is young and some of its security fixes are unconfirmed. The better-known free edition of ONLYOFFICE is **view-only** on phones, which rules it out. No mature Flutter-native editor was found, so the editor would run as a web page inside the app, using a WebView (a browser window embedded in an app screen). None of these suites stores your users' files or knows about phone numbers, so that layer is your own work and probably the larger part of the project. The evidence does not support claiming parity with Google or Microsoft. **Nothing was tested on a device**, so treat this as a decision to run a proof of concept, not yet a decision to launch.

*Updated 31 December 2026: the first version recommended Euro-Office. The order changed because AI assistance and light licence obligations were added as priorities, and a further check found AI settings in Collabora's configuration but none in Euro-Office.*

*How to read the evidence. Facts without a label were read in the project's own code or documentation. "(Snippet)" means only a search-result summary was seen, because the page was blocked or not opened. "(Vendor claim)" means the maker says so. "(Inference)" is our reasoning. Information is as of 30–31 December 2026.*

## The decision: one choice, one fallback, clear triggers

| | Choice | Why |
|---|---|---|
| **Primary** | Collabora Online: CODE for testing, then self-built under your own brand | Lighter licence, built-in AI settings, a more established project and a clearer security process |
| **Fallback** | Euro-Office, using the signed production builds that Nextcloud publishes | Lower server cost, built around Microsoft file formats, and should fit Twake Drive |
| **Paid escape route** | ONLYOFFICE Developer Edition | Same family as Euro-Office, with phone web editors officially included, for a yearly fee |

Five findings would change the decision:

| If this happens | Then |
|---|---|
| Collabora cannot reliably edit and save on real phones, or feels slow on mobile data | Move to Euro-Office if it passes the same tests; otherwise get an ONLYOFFICE Developer quote |
| Euro-Office is clearly better on your own Microsoft files | Reconsider it, but only after its security fixes are confirmed |
| Nobody can own building and patching Collabora | Get a quote for a supported version, or postpone |
| Many of your users have iPhones older than iOS 16.4 | Offer those users viewing only, or test Euro-Office on them |
| Neither works well on mid-range phones | Launch with viewing and sharing only, and postpone editing |

## Only two real engines exist, and free phone editing separates them

An "engine" here is the core software that understands and edits the file. Among the products checked, there are two open source families with full word processing, spreadsheets and slides: ONLYOFFICE (including Euro-Office) and LibreOffice (including Collabora).

| | Euro-Office | Collabora Online | ONLYOFFICE free edition |
|---|---|---|---|
| **AI assistance** | None found built in | Built-in settings, off by default | Separate install |
| Documents, sheets, slides | Yes | Yes | Yes |
| Live co-editing | Yes | Yes | Yes |
| **Free editing on phones** | **Yes in code; practice disputed** | **Yes in code** | **No, view-only** |
| Where the heavy work happens | Mostly on the phone | Mostly on your server | Mostly on the phone |
| Licence | AGPL-3.0 plus notice terms | Mainly MPL-2.0 | AGPL-3.0 plus notice terms |
| Latest version seen | [9.3.10, 19 Dec 2026](https://github.com/Euro-Office/DocumentServer/releases) | [26.04.7-1, 16 Dec 2026](https://github.com/CollaboraOnline/online.mirror/tags) | [10.0.0, Oct 2026](https://github.com/ONLYOFFICE/DocumentServer/releases) |
| Main weakness | Young project, about six months of releases | More server load; per-user price for support | No phone editing; slower security fixes |

**ONLYOFFICE's own edition table lists phone web editors as absent from the free edition** ([ONLYOFFICE Readme](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)), and its code tells users that a commercial licence is required ([message text](https://github.com/ONLYOFFICE/web-apps/blob/master/apps/documenteditor/mobile/locale/en.json)). Removing its 20-connection cap in May 2026 did not change that.

**Whether Euro-Office phone editing works in practice is disputed.** Its code enables editing for documents, sheets and slides, and we rechecked this in the two newest versions ([Euro-Office code, 9.3.10](https://github.com/Euro-Office/web-apps/blob/v9.3.10/apps/documenteditor/mobile/src/lib/patch.jsx)). But OpenCloud, a file platform that integrates it, says the community setting gives phones "reading only" and that other settings are needed for editing ([OpenCloud documentation](https://github.com/opencloud-eu/opencloud/blob/63f2d0fecfe0/services/collaboration/README.md)). The difference may come from OpenCloud's own settings or connection method (inference). Much of the phone editing code also dates only from December 2026 ([commit history](https://github.com/Euro-Office/web-apps/commits/main/apps/documenteditor/mobile/src/lib)). Test this before relying on the fallback.

**The other options do not fit.** Univer has a modern open source core, but slides, live collaboration and Office file conversion are commercial products ([Univer README](https://github.com/dream-num/univer)). CryptPad now uses Euro-Office's editors itself ([CryptPad changelog](https://github.com/cryptpad/cryptpad/blob/main/CHANGELOG.md)). La Suite Docs, Grist and AppFlowy are useful tools, but none is a full Office suite. One Flutter package, [quds_office_editor](https://pub.dev/packages/quds_office_editor), claims native editing of all three formats. It is under four months old, comes from essentially one author, and its documentation does not mention co-editing.

Linagora, which makes the app you forked, uses the other family. Its workplace stack uses ONLYOFFICE by default ([configuration](https://github.com/linagora/twake-workplace-docker/blob/main/onlyoffice_app/docker-compose.yml)), and it also publishes an image based on Euro-Office ([linagora/onlyoffice-twake](https://github.com/linagora/onlyoffice-twake)). Which one it runs in production is not stated. This makes Euro-Office a credible fallback.

### AI assistance favours Collabora

Collabora's [configuration file](https://raw.githubusercontent.com/CollaboraOnline/online.mirror/main/coolwsd.xml.in) has settings for an AI assistant. It is off by default and works with any OpenAI-compatible service, including a model you host yourself. A news summary says the tools cover all three editors ([It's FOSS](https://itsfoss.com/news/collabora-code-26-04/), snippet). **Whether they work on phones is not confirmed.**

No built-in AI was found in Euro-Office: its [plugin bundle](https://raw.githubusercontent.com/Euro-Office/plugins/main/bundle.txt) contains none, though not every repository was checked. ONLYOFFICE publishes a separate AI plugin, not tested with Euro-Office.

With either editor, you could also add your own assistant: the user types a request, the AI proposes specific changes, and the user accepts them after a preview. Your app already has Scribe, an AI writing helper for email, as a starting point. File content would go to the AI provider unless you host the model, so ask for consent first.

## Against Google and Microsoft: good for everyday files, not equal

| Area | Honest position |
|---|---|
| Everyday documents, sheets, slides | Covered, with co-editing, comments and tracked changes |
| Opening Microsoft files accurately | Unproven. ONLYOFFICE says it is "fully compatible" ([vendor claim](https://github.com/ONLYOFFICE/DocumentServer/blob/master/Readme.md)); no independent 2026 test was found |
| Phone experience | Expect it to be behind (inference). No independent hands-on review was found |
| Offline editing | Behind. The web editors planned here need a connection |
| AI features | Probably behind (inference). Collabora has optional AI settings; phone support is not confirmed |
| Large sheets, pivot tables, macros | Unknown. No independent test was found |
| Data control | An advantage: files and editor stay on servers you run |
| Sharing by phone number | A possible advantage. The Google and Microsoft help pages found describe email accounts and links (snippets), not phone numbers as an identity |

**Your advantage would be the sharing experience and data control, not a better spreadsheet.** A fair public promise is "create, edit and share Office files with anyone in your contacts". Avoid "a full replacement for Google Docs or Microsoft 365".

Euro-Office is probably the better fit if users mostly exchange Word, Excel and PowerPoint files, because its engine is built around those formats (inference). That is its main advantage, so test Collabora with real Microsoft files early. Collabora is the natural choice for OpenDocument files, the LibreOffice format.

## Integration: a web editor inside a native Flutter shell

Your app would draw the file list, contacts, sharing and notifications natively. Tapping a file would open the editor in a full-screen WebView:

1. The app asks your server to open a file.
2. Your server checks that this user may view, comment on or edit it, then returns a short-lived, one-time link.
3. The WebView opens the link, and the editor server fetches the file from your storage.
4. When editing ends, the editor server hands the new version back and your server saves it.

This pattern has a precedent: Nextcloud's mobile apps open web editors through one-time links ([Nextcloud developer manual](https://github.com/nextcloud/documentation/blob/6e16b4d81d86/developer_manual/digging_deeper/direct_editing.rst)). No maintained Flutter package was found for either editor, so you would write a small wrapper.

**Part of the groundwork is already in your app.** It includes the WebView plugin and a `workplace` module that opens Twake Drive, Linagora's file storage product, to pick files. That module currently supports only picking files with read-only permission, so opening and editing would be new work.

The effort is in the details that web editors handle poorly on phones:

| Known trouble spot | Evidence |
|---|---|
| Copy and paste | Nextcloud's Android app needs [native code to paste into Collabora](https://github.com/nextcloud/android/blob/73e300dd8953/app/src/main/java/com/owncloud/android/ui/activity/RichDocumentsEditorWebView.kt) |
| iPhone keyboard covering text | Nextcloud's iOS app [resizes the editor by hand](https://github.com/nextcloud/ios/blob/cd72d7b4d55a/iOSClient/Viewer/NCViewerRichdocuments/NCViewerRichdocuments.swift) |
| Blank editor on iPhone | ONLYOFFICE's guide includes a [workaround for iOS](https://github.com/ONLYOFFICE/api.onlyoffice.com/blob/116815becbab/site/docs/docs-api/get-started/how-it-works/mobile-integration/mobile-integration-on-ios-devices.md), likely needed for Euro-Office too (inference) |
| Older iPhones | Collabora's web editor needs [iOS 16.4 or later](https://github.com/CollaboraOnline/online.mirror/blob/15f50e58504d/browser/package.json); your app supports iOS 15, so older phones would need viewing only |
| Large files on cheap phones | No reliable measurements were found |

Do not depend on Euro-Office's native mobile apps yet. The project calls them "early development", with Android at alpha stage and the iOS editors "not started" ([MobileEditors](https://github.com/Euro-Office/MobileEditors)). Separate iOS code repositories were active in December, so that iOS status may be out of date.

App store risk looks low, because the editor sits inside a real mail and calendar app. Apple does require reporting and blocking tools for user-shared content, and restricts how paid plans are sold ([App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)). Google's current policy text could not be read.

## Storage and phone-number sharing are yours to build

The editors need a "drive": a service that keeps files, versions and permissions.

| Option | Good | Not so good |
|---|---|---|
| **Twake Drive** (runs on cozy-stack) | Your app already connects to it; it [opens and saves Office files](https://github.com/cozy/cozy-stack/blob/6ed364bd98b0/docs/office.md) and supports S3-type file storage | Only view and edit roles documented; no Collabora support seen; running cost for many consumers not sized |
| **Your own small file service** | Fits phone-number identity exactly; can support both editors | You build and maintain everything |
| **OpenCloud** | [Supports several editors](https://github.com/opencloud-eu/opencloud/blob/63f2d0fecfe0/services/collaboration/README.md) and S3 storage | Another platform to run; no comment-only role seen |

**For Collabora, build your own small file service.** Collabora uses a standard called WOPI (a common way for editors to talk to file storage). Your service must describe a file, send it and save it, and check permissions each time. It can keep files in S3-type storage. You need custom work for phone-number sharing anyway, so the two fit together, and a WOPI service makes changing editors later easier.

This is the main price of choosing Collabora. No WOPI support was found in cozy-stack, so Twake Drive cannot simply be switched on. **If you fall back to Euro-Office, Twake Drive becomes the shorter route**, because cozy-stack uses the ONLYOFFICE connection method that Euro-Office inherits. We did not test that pairing.

**No product reviewed was seen to offer sharing by phone number, so this part is custom in every option.** The recommended design (our proposal) is:

- **Share with an account, not a number.** Look up the number, then grant access to that person's internal account. Numbers get reassigned: a Princeton study found that 171 of 259 available recycled numbers were still linked to accounts on popular sites ([Princeton](https://collaborate.princeton.edu/en/publications/security-and-privacy-risks-of-number-recycling-at-mobile-carriers/)).
- **Invite people who are not users yet.** Send an expiring, single-use invitation that opens only after they verify that exact number. Leave the document title out of the SMS.
- **Prevent number harvesting.** Researchers checked over 100 million numbers an hour through WhatsApp's contact lookup before it was fixed ([study](https://arxiv.org/abs/2511.20252)). Limit lookups, and do not reveal whether a number is registered.
- **Default to named people.** Make "anyone with the link" a deliberate choice that expires and can be revoked.
- **Check permission on every open and every save**, so removing someone takes effect quickly.

Privacy law duties for uploaded address books, such as GDPR, were not researched and need separate advice.

## Licensing is workable, and per-user pricing is the cost to avoid

**Collabora asks less of you.** Its main licence, MPL-2.0, requires you to share changes you make to its files, and you must remove Collabora's name and logos from custom builds ([branding rules](https://github.com/CollaboraOnline/online.mirror/blob/main/browser/branding/README.md)). Its trademark policy could not be read, so ask before showing unmodified CODE to customers.

Euro-Office uses AGPL-3.0, like your app: you must offer users the source code of the version you modify and run. A visible notice must also identify ONLYOFFICE as the original developer ([Euro-Office licence](https://github.com/Euro-Office/DocumentServer/blob/main/LICENSE)), so you cannot hide where the editor came from.

**Neither option is free of obligations.** Neither licence shows an obvious blocker, but have a lawyer confirm this before launch, including app store distribution.

| Option | Licence cost | Confidence |
|---|---|---|
| Euro-Office | €0; paid support is available for the signed build, price not found | Licence read directly |
| Collabora, self-built | €0, plus your own build and security work | Licence read directly |
| Collabora, supported | Sources conflict: about [€20 per user per year](https://www.collaboraonline.com/test-home-page/), or [€3 per user per month](https://www.collaboraoffice.com/pricing) (€36 a year) | Snippets; get a quote |
| ONLYOFFICE Developer | About [$9,795 per year for 250 simultaneous connections](https://www.componentsource.com/product/onlyoffice-docs-developer/prices) at a reseller | Snippet; get a quote |

**Self-building matters, because Collabora's list price does not suit a free consumer app.** At €20 a year, 100,000 registered users would cost **€2 million a year**, because it counts everyone with access rather than those editing at once. A negotiated hosting deal would be essential. Its free ready-made edition, CODE, is not recommended by Collabora for production (snippet).

Servers should cost little at pilot size. ONLYOFFICE's guidance suggests 2 processor cores and 4 GB of memory for 100–200 users ([help centre](https://helpcenter.onlyoffice.com/docs/installation/docs-community-sys-reqs-windows.aspx), snippet). A Hetzner server with 4 shared cores and 8 GB is listed at about €8.49 a month before tax ([price tracker](https://northflank.com/blog/hetzner-cloud-server-price-increases), third party).

| People editing at once | Euro-Office (assuming ONLYOFFICE's guidance applies) | Collabora (by its own rule) |
|---|---|---|
| 40 | 1 server, about €8.49 a month | 1 server, about €8.49 a month |
| 200 | 1 server, or 2 for safety, about €17 | About 5 servers, about €42 |
| 1,000 | Needs a cluster; not sized | About 25 servers, about €212 |

These are our calculations from vendor guidance. They exclude storage, backups, spare capacity and staff time. Euro-Office publishes no sizing figures that we found, and dedicated processors cost far more, so load-test before budgeting. Collabora needs more servers because it draws the pages on the server, while Euro-Office leaves most of that work to the phone.

## Phone quality and security upkeep are the biggest risks

| Risk | Why it matters | What to do |
|---|---|---|
| **Patching your own Collabora build** | Self-building means nobody patches it for you. Collabora published several security advisories in 2026, including a high-severity one about unauthenticated file conversion running macros ([advisories](https://github.com/CollaboraOnline/online/security/advisories)) | Name an owner, follow the advisories, and keep file conversion closed to the public |
| **Lag on slow connections** | Collabora sends edits to the server and gets updated page images back (inference; not measured) | Test on 4G and on a deliberately slow connection |
| **Euro-Office: unconfirmed security fixes** | ONLYOFFICE versions before 10.0 have a serious flaw that lets attackers run code on the server ([INCIBE](https://www.incibe.es/en/incibe-cert/early-warning/vulnerabilities/cve-2026-110385), snippet). Euro-Office was forked from 9.3.1. It made [security fixes in December](https://github.com/Euro-Office/server/commits/main), but we could not confirm that they cover everything | Get written confirmation for CVE-2026-110385, CVE-2026-110652 and the fixes in ONLYOFFICE 10.0.5. **No confirmation, no launch on Euro-Office** |
| **Euro-Office: young project** | The first stable release was in June 2026 (snippet), and governance is still informal ([project profile](https://github.com/Euro-Office)) | Use Nextcloud's signed builds; keep the editor replaceable |
| **Euro-Office: licence dispute** | ONLYOFFICE accused Euro-Office of violations in March 2026 (snippet). Both now use the same extra terms, but no formal settlement was found | Keep the required notices; ask a lawyer |
| **Phone quality** | No independent evidence was found for either suite | Test before building the full feature |
| **Malicious files** | Users will open files from strangers | Isolate the editor server, turn off macros and plugins, patch quickly |

Collabora is not free of security problems. A critical 2026 flaw hit its built-in Nextcloud version, although Collabora says standalone servers were not affected ([advisory](https://github.com/CollaboraOnline/online/security/advisories/GHSA-g3vx-3m76-fghh)). It does have a clear written disclosure policy. Whichever you choose, someone must own fast patching.

## Proof of concept: three stages, each a go or no-go

Use at least one mid-range Android phone, one low-cost Android phone and two iPhones, including one on the oldest iOS version you intend to support. Collect 30–50 real Word, Excel and PowerPoint files. The thresholds below are our suggestions; agree on them before testing.

**Stage 1: can people edit on a phone?** Run CODE and Euro-Office on a test server and open both inside a bare Flutter WebView. Connect Euro-Office using the same method as Twake Drive.

| Check | Pass | Fail |
|---|---|---|
| Edit and save | All three file types save correctly on every phone, 20 times out of 20 | Any type is view-only, or any edit is lost |
| Typing, copy and paste | Text stays visible, and paste works both ways with other apps | Keyboard hides the text, or paste does not work |
| File accuracy | At least 90% of test files open with no serious layout or formula error, and none is damaged on saving | Below 90%, or any damaged file |
| Speed | A typical file opens within 5 seconds on 4G, and typing keeps up on a slow connection | Regularly over 10 seconds, or typing visibly lags |
| AI on phones | The assistant opens and its changes can be undone | Not available on phones: plan your own assistant (not a reason to reject the editor) |
| Stability | 30 minutes of editing without a crash | Repeated crashes on a mid-range phone |

Results between a pass and a fail need a judgement call. If Collabora fails and Euro-Office passes, switch. If both fail, ship viewing only.

**Stage 2: does sharing work?** Connect the winning editor to storage: a small WOPI service for Collabora, or Twake Drive for Euro-Office.

| Check | Pass | Fail |
|---|---|---|
| Share by phone number | The contact gets a notification and opens the file with the correct role | Wrong person or wrong role |
| Edit together | Two phones see each other's changes, and both sets are saved | Changes lost or overwritten |
| Remove access | A removed person cannot reopen or save | Old links still work |
| Invite a non-user | Works only after verifying the invited number | Anyone holding the link gets in |

**Stage 3: is it safe and affordable?**

| Check | Pass | Fail |
|---|---|---|
| Security | Collabora: a named owner and a tested update within days of an advisory. Euro-Office: written confirmation for the listed flaws | No owner, or no clear answer |
| Load | 100 simulated editors on the planned server without errors | Failures or heavy slowdown |
| Storage cost | A measured storage and server cost per user that you can afford | Cost unknown or too high |
| Legal | Lawyer approves notices, source publication and store distribution | Unresolved objection |

Your repository's rules also require a new feature like this to be approved and recorded in a release plan or decision record before it is built. A separate `office` module would keep it clear of the upstream Twake Mail code.

## Conclusion

The editor is the replaceable part of this feature. What NumberInbox would own is the layer around it: files, permissions, and sharing with a phone contact as easily as sending a message. Keep the connection to the editor thin, so that an editor that disappoints on phones or a licence that changes costs you a migration and not the product.

The most useful next step is also the cheapest: put both editors on real phones and try to edit and save a file. That settles the biggest unknown in this research before any money goes into storage or sharing.
