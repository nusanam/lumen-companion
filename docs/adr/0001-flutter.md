# ADR 0001: Flutter for the companion app

Status: accepted (portfolio). Date: 2026-12.

## Context
- The target team's job description names Flutter as a plus and asks for iOS and/or Android.
- One engineer owns band, phone and cloud. Two native codebases double the BLE surface to test.
- US pregnancy-app users skew iPhone (about 74% of US smartphone users aged 18 to 29 use an iPhone, Recon Analytics 2026), so iOS cannot be second-class.

## Decision
Flutter (Dart), one codebase for iOS and Android. Native code only where the OS
forces it: an Android foreground service for background streaming, and iOS
AccessorySetupKit / state restoration.

## Consequences
- Background BLE is still per-platform work, whatever the UI framework.
- Regulation does not change with the OS: FDA regulates the device and software function, not iOS vs Android.
