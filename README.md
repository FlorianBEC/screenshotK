# ScreenshotK

A lightweight screenshot capture and annotation tool for macOS.

## Features

- **Multiple capture modes**: Region selection, window capture, fullscreen
- **Annotation tools**: Arrows, rectangles, ellipses, lines, freehand drawing, text
- **History management**: Browse and reuse previous screenshots
- **Clipboard integration**: Quick copy to clipboard with paste helper for Claude
- **Global keyboard shortcuts**: Fast capture without switching apps
- **Menu bar app**: Stays out of your way

## Requirements

- macOS 14.0 (Sonoma) or later
- Screen Recording permission

## Installation

### From source

```bash
git clone https://github.com/FlorianBEC/screenshotK.git
cd screenshotK
swift build -c release
```

The built app will be in `.build/release/ScreenshotK`.

### Pre-built

Download the latest release from the [Releases](https://github.com/FlorianBEC/screenshotK/releases) page.

## Usage

1. Launch ScreenshotK
2. Grant Screen Recording permission when prompted
3. Use keyboard shortcuts or menu bar to capture:
   - **Region**: Select a custom area
   - **Window**: Pick a specific window
   - **Fullscreen**: Capture entire screen

4. Annotate your screenshot with the toolbar
5. Copy to clipboard or save to file

## License

[PolyForm Noncommercial 1.0.0](LICENSE) - Free to use and modify, commercial use prohibited.
