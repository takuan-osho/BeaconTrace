# BeaconTrace

BeaconTrace is a native macOS Wi-Fi analyzer built with SwiftUI, CoreWLAN,
CoreLocation, Swift Charts, and Swift Testing.

## Run

```sh
./script/build_and_run.sh
```

The script builds the Swift package, stages `dist/BeaconTrace.app`, writes the
bundle `Info.plist` with Location Services usage strings, stops any existing
BeaconTrace process, and launches the fresh app bundle.

For process verification:

```sh
./script/build_and_run.sh --verify
```

## Test

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

`script/build_and_run.sh` automatically uses `/Applications/Xcode.app` when it
exists, because the local Command Line Tools developer directory cannot build
this package reliably on this machine.

## Traceability

- Requirement: `FR-5nsmh`
- ADR: `ADR-ifyc8`
- Implementation task: `T-4ynzy`
