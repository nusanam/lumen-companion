# CLAUDE.md: how agents work in this repo

This is a band → phone companion app for a (fictional) maternal wearable.
Treat it like software for a connected medical device: spec first, tests
first, every change traceable. Speed comes from discipline, not from skipping it.

## Commands
- `flutter analyze`: must be clean
- `flutter test`: must pass
- `dart run tool/trace_check.dart`: must pass; regenerates docs/TRACEABILITY.md

## The loop (follow it for every change)
1. **Spec.** Find or add the requirement in `SPEC.md` (ID, text, status, risk link).
   If the change touches safety, add or update a row in `docs/RISK.md`.
   Stop and ask the human if a requirement is ambiguous. Do not guess at protocol details.
2. **Failing test.** Write the test first. Its name starts with the REQ id,
   e.g. `test('REQ-SES-01 drops a notification delivered twice', ...)`. Run it, show it fails.
3. **Smallest change** that makes it pass. No drive-by refactors.
4. **Verify.** Run analyze, test and trace_check. Paste the summary lines.
5. **Mark status** in SPEC.md (`Implemented`) only when a test covers it.
6. **Commit** one requirement per commit: `REQ-XXX-NN: <what>`.

## Hard rules
- Never weaken, skip or delete a test to get green. If a test is wrong, say why and ask.
- The decoder never throws on bad bytes. It returns `DecodeFailure`.
- Never display a value flagged maternal-HR-suspected as the baby's heart rate (HAZ-03).
- "No data" must never look like "normal data" in the UI (HAZ-05).
- Protocol facts come from `docs/BAND_PROTOCOL_v0.3.md` and the fixtures, not memory.
  When the doc and a fixture disagree, add an Open Question to SPEC.md and flag it.
- No PHI in logs, fixtures, or test names.
- New dependencies need an ADR in `docs/adr/` (check the license).
- UI code depends on `BandTransport`, never on a BLE plugin directly.

## Layout
- `lib/protocol/`: packet decode/encode, CRC. Pure Dart, no Flutter imports.
- `lib/session/`: SessionBuffer (dedupe, seq unwrap, gaps, reboot) and controller.
- `lib/transport/`: `BandTransport` interface, simulator, BLE (universal_ble).
- `lib/ui/`: screens.
- `test/fixtures/bench-capture.hex`: real-format packets incl. a duplicate, wrap, gap, bad CRC, short packet.

## Review checklist (use before saying "done")
- Does every changed behavior map to a REQ id and a test?
- What happens on: duplicate, gap, wrap, reboot, corrupt CRC, disconnect mid-stream?
- Anything that could show stale or missing data as current?
- Any new permission, background mode or dependency? Is it in an ADR?
