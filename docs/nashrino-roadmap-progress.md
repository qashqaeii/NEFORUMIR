# Nashrino roadmap progress

2026-12-07 — Phase 1 active. Baseline ae04619.

## Phase 1 acceptance
- [ ] All 12 selected existing adapters audited and user-facing strings Persian.
- [ ] Dynamic validation and errors localized.
- [ ] Browser extension localized.
- [ ] Full Persian help content and valid links.
- [ ] RTL verified on all screens.
- [ ] Persian digits and Jalali dates verified.
- [ ] Localization regression tests and APK CI green.

This iteration: fixed malformed shared handoff label getter (stray English suffix causing syntax error), localized shared connect/publish errors, corrected relative date classification, added regression assertions and core handoff CI step. Existing tests may have stale English expectations; inspect CI and adapter overrides next. No test execution verified locally. 0/7 full phase criteria verified.

## Remaining phases
2 Design system; 3 stability/security/CI; 4 Iranian networks; 5 central backend; 6 cloud scheduling; 7 AI; 8 content studio; 9 analytics; 10 teams; 11 subscriptions; 12 commercial readiness. Each requires working code, tests, docs and acceptance evidence. No phase marked complete without verification.

## 2026-12-07 — iteration 2
Previous Android APK run 47934369415: Persian localization regression passed; core handoff tests failed on stale English expectation for Snapchat intro; APK skipped. Localized remaining Snapchat and WhatsApp adapter instructions, notes and validation, and updated affected assertions while retaining functional checks. New CI not yet verified. Phase 1 remains 0/7 fully verified. Next: other handoff adapters, remaining dynamic strings, extension and CI follow-up.

## 2026-12-08 — iteration 3
Android APK run 47944246952 completed successfully for 26a5531. Localized descriptor notes, requirements, cost and onboarding plus selected validation and handoff strings for Google Business, Locals, Parler and Substack. Updated affected handoff assertions. Remaining manual instructions and dynamic media notes in these adapters still need translation; external UI labels retained where helpful. New CI pending; phase 1 remains 0/7 fully verified. Next finish these adapters, check CI and extension.

## 2026-12-08 — iteration 4
Android APK run 47953565760 failed core handoff regression: four translated intros still expected English. Updated those assertions and translated remaining manual instructions, media notes, Locals warnings and community help, Parler subscription help, Substack article instructions. Preserved external button labels and functional identifiers. New CI pending; 0/7 full phase criteria verified. Next audit extension and other adapters; check new CI and article-specific tests.

## 2026-12-08 — iteration 5
Android APK run 47962673458 succeeded for 47859d8. Localized browser popup, panel, bridge errors and selected content progress messages in source and bundled Chrome/Firefox copies. Pairing accepts Persian and Arabic-Indic digits; existing pairing regression now exercises mixed digits. Remaining recipe messages, raw external errors and browser test expectations require follow-up. Browser tests not run in this iteration; 0/7 full criteria verified. Next localize recipes and align browser tests, enable browser CI and verify bundled parity.

## 2026-12-08 — approved product scope
Only X, Threads, Facebook, LinkedIn, Instagram, TikTok, YouTube Posts, Pinterest, YouTube, Telegram, WhatsApp and WordPress are in scope for new connections and localization. The other 39 adapters are retained for legacy data compatibility, not offered in the new-account gallery or deep-link flow. Phase 4 remains Bale, Eitaa, Rubika, Aparat, Soroush Plus and Gap; do not advertise them as working until implemented and verified. Existing accounts and scheduled data must not be deleted. Further audit of legacy account and composer surfaces is pending. Scope regression test added; CI not yet verified. Phase 1 remains 0/7 verified.

## Approved scope follow-up
Added a product-facing account provider; account management and composer destination picker use it. Default and automatic selections and explicit new selections use the allowlist. Raw account lookup, existing post targets, history and scheduler remain unchanged to preserve legacy data and prior commitments. Existing legacy drafts and scheduled posts are not migrated or cancelled. Further audit of direct connection services, dashboard, extension and legacy draft editing remains open. CI pending.

## Runtime scope enforcement
Owner confirmed there is no user data in the app. Production and demo AppServices now instantiate only the 12 approved adapters, rather than exposing the full registry to runtime consumers. Demo seeds use approved destinations only. Source adapters remain intact; no database deletion. Added exact runtime registry regression test. Extension permissions and independent build/test verification remain pending.

## Browser extension scope
Restricted Chrome and Firefox content-script host matches to approved existing supported hosts; source and bundled manifests synchronized. Content scripts reject jobs outside the approved platform IDs, including on manually injected pages. Existing recipes retained in source. CI and live browser tests pending.

## Selected adapter localization follow-up
Translated exact user-facing authentication, configuration, validation and publishing failure literals in 10 selected adapter files. Preserved error kinds, identifiers and API payloads. WhatsApp and YouTube Posts were inspected but no matching literals changed. Multiline descriptor notes, dynamic errors, related helper files and regression expectations remain to audit. CI not verified; phase 1 not complete.

## Descriptor localization
Localized remaining English descriptor notes, requirements and API cost summaries in WordPress, Telegram, LinkedIn, Threads and X. X paid API is explicitly distinguished from free manual publishing. CI and full localization acceptance remain pending.

## Persian quick-start guides
Added Persian quick-start, connection, limits and troubleshooting sections to all 12 selected platform guides, preserving original English technical reference. Full Persian translation of detailed reference remains open. Prior APK run 48001814887 in progress when checked. No phase completion claimed.

## Offline guides and locale regression
Synchronized all 12 Persian quick-start guides into checked-in offline assets. Applied Persian locale and delegates to startup MaterialApp as well as existing main router. Added Nowruz, digit and relative time regression tests. Previous APK run 48002301443 pending at inspection. Full page audit and test execution remain open.

## Browser extension dynamic messages
Localized nine remaining dynamic messages for automatic posting, tags, age ratings, AI labels, poll and quiz fields in source and both bundled browser copies. Preserved site selectors and protocol values. APK run 48002477943 pending at inspection; browser runtime tests and remaining localization audit not complete.

## API helper localization
Translated 50 exact error literals across eight selected API helper files. Preserved raw diagnostic fields, error kinds, interpolation and retry flags. Remaining multiline messages, upstream error details and test expectations require audit. CI run 48002477943 cancelled; latest run 48002781273 pending at inspection. Phase 1 remains open.

## In-app connection instructions
Translated seven descriptor notes and full embedded BYOK setup instructions for TikTok and YouTube, plus Pinterest notes and account placeholders. Preserved OAuth scopes, redirect and API identifiers. Tests not awaited; remaining localization audit and acceptance open.

## Facebook and Instagram setup and validation
Localized Facebook descriptor, connection forms and embedded guides; Instagram media notes and 14 validation messages. Preserved field keys, validation codes and OAuth scopes. Remaining GIF message, other resources and test audit open; no phase closure claimed.

## Subscription and media display resources
Localized X subscription help and weighted-count/media notes, Instagram GIF validation and photo-fit labels. Reviewed YouTube Posts and WhatsApp adapter resources; their main user-facing instructions are already Persian. No tests awaited. Full localization acceptance remains open.

## RTL and Persian dates/numerals audit
Reviewed calendar, time formatter, schedule summary, schedule sheet, activity and post details. Localized activity counts, schedule summary and time-zone messages, changed physical left/right alignments to directional, normalized Arabic-Indic digits in display helper. Gregorian storage and scheduling unchanged. Wider UI audit and tests pending.

## Additional RTL and numeric UI pass
Commits 9b001f3 and 966fad2 plus this change update account connection, composer, media, queue, shell, handoff and progress widgets with directional alignment/padding and Persian display counts. Kept URLs, secrets, version strings and numeric inputs unchanged. Static targeted audit only; remaining screens and visual regression verification pending.

## 2026-12-08 — Character budget localization
Previous HEAD 6dadc565 Android APK CI succeeded. Localized remaining character ring tooltips and thread/remaining counts; preserved calculation, thresholds and animation keys. Added widget regression for unlimited, bounded, overflow and thread modes. Acceptance: Persian labels/digits and unchanged remaining values; test execution pending. Phase 1 remains open; scope audit and remaining screens next.
