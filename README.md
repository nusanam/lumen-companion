# lumen-companion

A Flutter companion app for **Lumen**, a fictional maternal wearable band.
It decodes the band's BLE packets, keeps a trustworthy session buffer, and runs
end to end against a band simulator, so it works with no hardware.

> Practice / portfolio project. Not a medical device. Not for clinical use.

## Why it exists

I'm a full-stack health-tech engineer (React/TS, Python/Django, Postgres, AWS)
learning the band → phone → cloud stack. This repo shows how I work with AI
coding agents on safety-relevant software: **spec first, test first, every
requirement traced to a test and a hazard.** The cloud side is
[`lumen-ingest`](../lumen-ingest) (TypeScript).

## Run it

```
flutter pub get
flutter test                       # 17 tests
flutter analyze
dart run tool/trace_check.dart     # traceability gate, writes docs/TRACEABILITY.md
flutter run                        # simulator is on by default
```

## What's here

| Area | Status |
|---|---|
| v0.3 packet decoder + CRC (never throws on bad bytes) | Done, tested on a bench capture |
| Session buffer: dedupe, seq wrap, gap report, reboot epochs | Done, tested |
| Band simulator with fault injection (drop, corrupt, duplicate, maternal HR, reboot) | Done, tested |
| Live UI against the simulator | Done, widget test |
| Real BLE (scan, connect, subscribe) via universal_ble | Skeleton, untested on hardware |
| Background streaming, bonding, reconnect, HIL on a dev board | Planned (see SPEC.md) |

## How the agent workflow works

- [`SPEC.md`](SPEC.md): requirements with IDs, status, and risk links, plus open questions for firmware.
- [`docs/RISK.md`](docs/RISK.md): starter hazard log (ISO 14971 style).
- [`docs/TRACEABILITY.md`](docs/TRACEABILITY.md): generated REQ → test table. CI fails if an Implemented requirement has no test.
- [`CLAUDE.md`](CLAUDE.md): rules for Claude Code in this repo (the loop, hard safety rules, review checklist).
- `.claude/commands/`: `/spec`, `/tdd`, `/review`, `/sim-fault` slash commands.
- [`docs/adr/`](docs/adr): why Flutter, why universal_ble (license check on flutter_blue_plus).

## Things the bench capture taught me

The protocol doc says multi-byte fields are little-endian, but every CRC in the
bench capture is big-endian. Rather than "fix" it silently, the decoder follows
the capture and SPEC.md logs it as open question Q-1 for firmware.
