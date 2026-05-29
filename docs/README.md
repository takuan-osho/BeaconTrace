# BeaconTrace TDL Documents

BeaconTrace documentation follows the Traceable Development Lifecycle (TDL)
layout.

## Structure

- `analysis/`: Problem exploration documents (`AN-xxxxx`)
- `requirements/`: Functional and non-functional requirements (`FR-xxxxx` and `NFR-xxxxx`)
- `adr/`: Architecture Decision Records (`ADR-xxxxx`)
- `tasks/`: Implementation task folders (`T-xxxxx`)
- `templates/`: Project-local TDL document templates

## Current Trace

- Source requirement: [FR-5nsmh](requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- Derived ADR: [ADR-ifyc8](adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- Implementation task: [T-4ynzy](tasks/T-4ynzy-build-native-macos-wifi-analyzer/design.md)
- Active analysis: [AN-e3s2i](analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- Active requirement: [FR-cf9il](requirements/FR-cf9il-target-ui-analysis-surface.md)
- Visual confidence requirement: [NFR-ubj4m](requirements/NFR-ubj4m-visual-verification-confidence.md)
- Analysis surface ADR: [ADR-esxfh](adr/ADR-esxfh-native-analysis-surface-rendering.md)
- Completed task: [T-smuj7](tasks/T-smuj7-improve-analysis-surface/design.md)
- Completed task: [T-k7p9x](tasks/T-k7p9x-channel-occupancy-curves/design.md)
- Proposed requirement (split off from FR-5nsmh Should item 4): [FR-8lgjh](requirements/FR-8lgjh-png-export-analysis-surface.md)

## Channel Footprint Graph Chain

- Source prompt: `prompt-2026-05-20-channel-footprint-graph`
- Active analysis: [AN-h8q4v](analysis/AN-h8q4v-advertised-channel-footprint-graph-analysis.md)
- Proposed requirement: [FR-b2x9k](requirements/FR-b2x9k-advertised-channel-footprint-graph.md)
- Proposed ADR: [ADR-r6m3q](adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md)
- Planned task: [T-p5w7d](tasks/T-p5w7d-advertised-channel-footprint-graph/design.md)

## Channel Footprint Copy Chain

- Source prompt: `prompt-2026-05-20-channel-footprint-copy-help`
- Active analysis: [AN-z3k9m](analysis/AN-z3k9m-channel-footprint-language-analysis.md)
- Proposed requirement: [FR-q6v8n](requirements/FR-q6v8n-channel-footprint-copy-and-help.md)
- Proposed ADR: [ADR-c9d2f](adr/ADR-c9d2f-non-spectrum-footprint-language.md)
- Planned task: [T-w8n4f](tasks/T-w8n4f-channel-footprint-copy-and-help/design.md)

## Wi-Fi Security Display Chain

- Source prompt: `prompt-2026-05-22-wifi-security-display`
- Active analysis: [AN-vnmz1](analysis/AN-vnmz1-wifi-security-display-analysis.md)
- Proposed security determination requirement: [FR-amenh](requirements/FR-amenh-wifi-security-determination-spec.md)
- Proposed UI display requirement: [FR-b8nce](requirements/FR-b8nce-wifi-security-ui-display-spec.md)
- Proposed robustness requirement: [NFR-uw2hu](requirements/NFR-uw2hu-security-parser-robustness-extensibility.md)
- Proposed ADR: [ADR-9ju7x](adr/ADR-9ju7x-ie-primary-security-model.md)
- Planned task: [T-6f20k design](tasks/T-6f20k-wifi-security-display/design.md), [T-6f20k plan](tasks/T-6f20k-wifi-security-display/plan.md)

## App Language Override Chain

- Source prompt: `prompt-2026-05-23-app-language-picker`
- Completed analysis: [AN-1n3l4](analysis/AN-1n3l4-app-language-override-analysis.md)
- Accepted requirement: [FR-9pug6](requirements/FR-9pug6-app-language-override.md)
- Accepted ADR: [ADR-8jmii](adr/ADR-8jmii-app-language-override-policy.md)
- Task in progress: [T-l5a4a design](tasks/T-l5a4a-app-language-override/design.md), [T-l5a4a plan](tasks/T-l5a4a-app-language-override/plan.md)
- Supersedes the OS-driven-only language policy in [T-g8yte](tasks/T-g8yte-settings-i18n/design.md) while preserving System Default as the default behavior.

## Xcode App Shell And SwiftPM Migration Chain

- Source prompt: `prompt-2026-05-29-xcode-shell-swiftpm-migration`
- Completed analysis: [AN-x2p7k](analysis/AN-x2p7k-xcode-shell-swiftpm-migration-analysis.md)
- Accepted requirement: [FR-m6v9d](requirements/FR-m6v9d-xcode-app-shell-swiftpm-modules.md)
- Accepted ADR: [ADR-q4h8s](adr/ADR-q4h8s-xcode-app-shell-swiftpm-modules.md)
- Task in progress: [T-r2b7x design](tasks/T-r2b7x-xcode-app-shell-swiftpm-migration/design.md), [T-r2b7x plan](tasks/T-r2b7x-xcode-app-shell-swiftpm-migration/plan.md)
- Refines the foundational native app target direction in [FR-5nsmh](requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md) and [ADR-ifyc8](adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md) by selecting Scenario D: an Xcode app shell with SwiftPM modules.
