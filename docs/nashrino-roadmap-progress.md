# Nashrino roadmap progress

2026-12-07 — Phase 1 active. Baseline ae04619.

## Phase 1 acceptance
- [ ] All 51 network adapters audited and user-facing strings Persian.
- [ ] Dynamic validation and errors localized.
- [ ] Browser extension localized.
- [ ] Full Persian help content and valid links.
- [ ] RTL verified on all screens.
- [ ] Persian digits and Jalali dates verified.
- [ ] Localization regression tests and APK CI green.

This iteration: fixed malformed shared handoff label getter (stray English suffix causing syntax error), localized shared connect/publish errors, corrected relative date classification, added regression assertions and core handoff CI step. Existing tests may have stale English expectations; inspect CI and adapter overrides next. No test execution verified locally. 0/7 full phase criteria verified.

## Remaining phases
2 Design system; 3 stability/security/CI; 4 Iranian networks; 5 central backend; 6 cloud scheduling; 7 AI; 8 content studio; 9 analytics; 10 teams; 11 subscriptions; 12 commercial readiness. Each requires working code, tests, docs and acceptance evidence. No phase marked complete without verification.
