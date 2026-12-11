# macxeyes

xeyes for macOS: floating eyes that follow the cursor.

- Drag the eyes to move them. Right click them, or use the menu bar icon, for style, size and options.
- `Click Through` lets clicks pass through the eyes. Turn it off again in the menu bar.

Needs macOS 15 or newer on Apple Silicon.

## Install

    brew install --cask choas/macxeyes/macxeyes

## Build

    xcodegen generate
    xcodebuild -project macxeyes.xcodeproj -scheme macxeyes -configuration Release -derivedDataPath build build
    open build/Build/Products/Release/macxeyes.app

## Add a style

1. Add a case to `EyeStyle` with its canvas, eye positions and pupil travel.
2. Add its drawing to `EyeRenderer`.

## Release

1. Raise `MARKETING_VERSION` in `project.yml` and run `xcodegen generate`.
2. Run `scripts/release.sh`. It builds, signs and notarizes the app and writes the zip and the cask to `build/release/`.
3. Publish the zip as GitHub release `v<version>` and copy the cask to [homebrew-macxeyes](https://github.com/choas/homebrew-macxeyes).

## License

MIT
