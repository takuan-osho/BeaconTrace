# PNG Export of Analysis Surface

## Metadata

- **ID**: FR-8lgjh
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Proposed
- **Date**: 2026-05-23

## Links

- **Analysis**: N/A - Not yet authored; expected to be created when this requirement is taken up for implementation.
- **Requirements**: [FR-5nsmh](FR-5nsmh-native-macos-wifi-analyzer-spec.md) - This requirement is split off from FR-5nsmh Should item 4 (formerly "Provide CSV export and PNG export").
- **Related ADRs**: N/A - No architecture decision yet; will likely be needed once the rendering path is chosen.
- **Tasks**: N/A - Not yet planned.
- **Issue**: N/A - No issue linked.
- **PR**: N/A - Not yet submitted.

## TL;DR

BeaconTrace should allow the user to export a PNG snapshot of the analysis
surface (channel chart, signal chart, or the full window) so that scan results
can be shared in reports, tickets, or chat without resorting to ad hoc OS-level
screenshots.

This requirement is currently a placeholder. It exists to track PNG export as
deferred scope outside of [FR-5nsmh](FR-5nsmh-native-macos-wifi-analyzer-spec.md)
and is intentionally low in detail until it is selected for implementation.

## Provisional Acceptance Criteria

These will be refined when this requirement transitions to Accepted. They are
listed here only to make the intent reviewable.

1. A user can save a PNG file of at least one analysis surface (channel chart
   is the primary candidate) from a documented entry point (menu, toolbar, or
   keyboard shortcut).
2. The exported file is written to a user-chosen location and is not uploaded
   anywhere.
3. The export honors the privacy redaction mode defined by
   [FR-q9x2p](FR-q9x2p-privacy-mode-sensitive-display-redaction.md) and
   [NFR-6m3kd](NFR-6m3kd-privacy-mode-leakage-resistance.md), so that
   sensitive identifiers are not leaked through the exported image.

## Open Questions

These must be answered before this requirement moves out of Proposed.

| Question | Notes |
| --- | --- |
| What exactly is exported? | Candidates: the channel chart only, the signal chart only, the full analysis surface, or the entire window. |
| What resolution / DPI? | A reasonable default versus a user-selectable choice. Retina vs 1x. |
| How is it invoked? | Toolbar button, File menu item, context menu on a chart, keyboard shortcut, or a combination. |
| What backing API is used? | SwiftUI `ImageRenderer` is the expected default; `Canvas`-based renderers may need their own path. |
| Privacy interaction? | Must integrate with privacy mode redaction. Verify that the rendered image inherits the same redaction as the on-screen view. |
| File format details? | Solid background vs transparent. Color space. Embedded metadata. |
| Localization in the rendered output? | If any text is rendered, locale and Dynamic Type behavior must be defined. |

## Non-Goals (provisional)

| Non-goal | Reason |
| --- | --- |
| PDF or SVG export | Out of scope for this requirement; consider as a future FR if requested. |
| Automatic scheduled exports | BeaconTrace is interactive; batch export is out of scope. |
| Uploading the exported image to any remote service | Conflicts with the on-device privacy stance from FR-5nsmh. |

## External References

- N/A - Derived locally from FR-5nsmh Should item 4.
