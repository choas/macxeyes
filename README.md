# macxeyes

xeyes for macOS: floating eyes that follow the cursor.

- Drag the eyes to move them. Right click them, or use the menu bar icon, for style, size and options.
- `Click Through` lets clicks pass through the eyes. Turn it off again in the menu bar.

## Build

    xcodegen generate
    xcodebuild -project macxeyes.xcodeproj -scheme macxeyes -configuration Release -derivedDataPath build build
    open build/Build/Products/Release/macxeyes.app

## Add a style

1. Add a case to `EyeStyle` with its canvas, eye positions and pupil travel.
2. Add its drawing to `EyeRenderer`.

## License

MIT
