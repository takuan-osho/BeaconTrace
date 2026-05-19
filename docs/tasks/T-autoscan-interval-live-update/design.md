# Auto Scan Interval Live Update Design

## Metadata

- **ID**: T-autoscan-interval-live-update
- **Type**: Task Design
- **Status**: Draft
- **Date**: 2026-05-19

## Links

- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Plan**: [plan.md](plan.md)

## Problem

Auto Scan reads `settingsStore.autoScanIntervalSeconds` only after each scan
completes and immediately before sleeping. If the interval changes while the
auto-scan task is already asleep, the old sleep duration remains in effect until
that sleep finishes.

The toolbar interval control is disabled while Auto Scan is enabled, but the
Settings window interval control remains editable. That means a user can change
the interval while Auto Scan is active and observe delayed behavior.

## Goals

- Persist interval changes through the existing `SettingsStore` clamping and
  `UserDefaults` write path.
- Make interval changes take effect for the active Auto Scan loop without
  waiting for the previous sleep to finish.
- Keep Auto Scan enable/disable, location permission, and scan cancellation
  behavior unchanged.
- Keep the change testable without relying on wall-clock timing where possible.

## Proposed Design

Add a `ScanStore.setAutoScanIntervalSeconds(_:)` entry point. This method writes
through `settingsStore.autoScanIntervalSeconds` so all existing clamping and
persistence behavior stays centralized in `SettingsStore`.

Track the Auto Scan loop phase internally as idle, scanning, or sleeping. When
Auto Scan is enabled, location is authorized, an auto-scan task is active, and
an interval update changes the effective clamped value, behavior depends on the
current phase:

- During scanning: do not cancel or restart the task. The current scan should
  complete normally, and the loop will read the new interval before entering
  its next sleep.
- During sleeping: cancel the sleeping loop and start a replacement loop that
  sleeps for the new interval before the next scan. This interrupts the old
  sleep without turning an interval change into "scan now."
- During idle or unauthorized/permission-required states: only persist the
  interval. Do not request permission and do not start a new Auto Scan loop.

This preserves in-flight scan behavior while ensuring a sleeping loop is no
longer stuck waiting for the old interval duration.

When Auto Scan is disabled, changing the interval only persists the new value
and does not start scanning.

Update both interval controls to use this `ScanStore` entry point rather than
binding directly to `SettingsStore.autoScanIntervalSeconds`. The toolbar remains
disabled while Auto Scan is active, but using the same setter keeps both controls
on one behavior path.

## Test Design

- Add a `ScanStore` test proving interval updates while Auto Scan is disabled
  persist the clamped value and do not trigger a scan.
- Add a `ScanStore` test proving interval updates while Auto Scan is enabled
  and sleeping reschedule the active loop without waiting for the old interval
  and without immediately scanning. Use the old interval at the upper bound and
  observe loop/sleep state or a restart-generation signal directly; use timeouts
  only as failure bounds.
- Add a `ScanStore` test proving interval updates during an in-flight scan do
  not cancel or suppress that scan's normal completion.
- Add a `ScanStore` test proving interval updates while Auto Scan is enabled but
  location is not authorized do not request permission and do not start
  scanning.
- Add a `ScanStore` test proving an update to the same effective clamped value
  does not reschedule the active loop.
- Keep existing `SettingsStore` range and persistence tests as the authority for
  clamping behavior.

## Non-Goals

- Do not redesign Auto Scan scheduling into a separate controller.
- Do not make the toolbar interval control editable while Auto Scan is enabled.
- Do not change the configured min/max interval range.
- Do not change startup policy or location permission behavior.
