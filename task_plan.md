# GBWhatsRust — ZapFast Plus base cutover

## Goal
Use the actual MIT-licensed `lucasapolinarioo/zapfast-plus` application at v0.24.0, commit `1f8ffe232eeca60cc1e5b53a8cbe2b04389400c7`, as GBWhatsRust's source foundation. The product is branded GBWhatsRust with a GBWhatsApp-style default theme; data-bearing storage and keyring names remain WhatsRust for profile compatibility. This supersedes independently recreating base/Plus parity in the previous application.

## Approved design
- Keep Plus's Rust/egui/fastframe application architecture, UI, archive and media/call engines; do not graft those workflows onto the retired client.
- Rename product/executable/platform identity to GBWhatsRust while retaining MIT notices, source provenance and upstream credits.
- Use a separate profile namespace. Do not import history or adopt old WhatsRust, ZapFast, FastsApp or FastWhatsApp profiles. The user approved a fresh profile and later linking.
- Preserve previous source/build inputs/launcher in `.migration/legacy-before-plus`; leave existing packages, artifacts, exports and live profiles untouched.
- No inherited Plus update feed may overwrite GBWhatsRust. Without a trusted GBWhatsRust publisher, update attempts must explain that manual installation is required.
- Keep strict memory thresholds in `docs/parity/quality-gates.md`; switching foundations does not establish memory acceptance.

## Steps
- [x] Inspect current project and pinned Plus manifest; obtain explicit cutover/profile approval.
- [x] Fetch pinned source and preserve previous application before installing Plus source at project root.
- [x] Complete product/platform identity, isolated storage and update boundaries.
- [x] Verify compilation and affected caller tests after integration; exercise isolated Windows startup and product identity.
- [x] Document new build/launch/profile behavior and verification limits without promoting a stable package.

## Current Phase
Actual Plus source is now the GBWhatsRust application base, with the GBWhatsApp-style theme and green icon artwork. Native debug build and 54 scoped tests passed (one notification test ignored). Isolated Windows launch showed WhatsRust, created the separate profile layout and shut down through profile-scoped quit with exit 0. Evidence: `artifacts/plus-base-cutover/verification.log` and `smoke.json`.

## Next Step
Strict clippy and the full suite pass (2678 passed, 0 failed, 14 ignored); the six earlier failures were test/fixture corrections with no product-behavior change. Release QR-idle gate is unmet (best invalid run 127.227 MiB WS / 103.992 MiB private against 95.207 / 87.699; foreground lost). Live-account acceptance, release packaging/signing and memory reduction remain unverified. No stable package was promoted.

## Constraints
No live sends, pairing, unlinking, account mutations or stable-package promotion. Preserve all existing user data. Fixture startup is not authenticated acceptance. No claim of full runtime parity or memory compliance without corresponding measurements.

## Provenance and recovery
Pinned original source remains in `.migration/plus-source`; old application inputs remain in `.migration/legacy-before-plus`. The workspace was recorded as not under Git; no repository history or commit claim is inferred from imported files.
