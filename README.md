# Mini Playback Controls for foobar2000 (macOS)

A compact version of foobar2000's `playback-controls` bar, without the album art, the
seekbar and the time labels. It's meant for layouts that already show the cover and a
seekbar somewhere else, and is intended to be used with an external seekbar component such as
[Waveform Seekbar](https://github.com/JendaT/fb2k-components-mac-suite#waveform-seekbar).

![foobar2000 with a waveform seekbar on top, the album cover on the left, and the playlist with the mini playback controls below it on the right](docs/images/layout.jpg)

- Artist and title, previous / play-pause / next, format info and volume
- Same fonts, spacing and button images as the default bar
- Play/pause always in the center, whatever the length of the title
- Format info in two lines: the codec on top; bitrate, sample rate and channels below
- [Adjustable height](#changing-the-height): drag the divider, or set it in the layout. It
  starts at 48 pt, like the default bar
- In narrow panels the text shortens first; the buttons always stay

![The mini playback controls bar: artist and title, transport buttons, format info and volume](docs/images/controls-bar.jpg)

## Requirements

- foobar2000 2.x for macOS
- macOS 12 or later, Apple silicon or Intel

## Installation

### 1. Install the component

1. Download `foo_mini_playback_controls.fb2k-component` from the
   [latest release](https://github.com/wlo2/Foobar-mini-playback-controls/releases/latest).
2. In foobar2000, open **Preferences → Components**, click **+** and choose the file.
3. Restart foobar2000. **Mini Playback Controls** should now be in the list of components.

<details>
<summary>Manual installation</summary>

A `.fb2k-component` file is a zip archive. Unpack it, and copy
`foo_mini_playback_controls.component` from its `mac` folder to:

```
~/Library/foobar2000-v2/user-components/foo_mini_playback_controls/
```

Create the folder if it doesn't exist, then restart foobar2000.

</details>

The component is not notarized by Apple. If macOS refuses to load it, clear the download flag
and restart foobar2000:

```bash
xattr -dr com.apple.quarantine ~/Library/foobar2000-v2/user-components/foo_mini_playback_controls
```

### 2. Add it to the layout

Open **View → Layout → Edit Layout**. Keep a copy of the current text in case you want to go
back, then replace `playback-controls` with `mini-playback-controls`.

For example, this layout has a waveform across the top, the cover on the left, and the
playlist with the default controls on the right:

```
splitter style=thin
 waveform-seekbar
 splitter vertical style=thin
  albumart type="front cover"
  splitter style=thin
   playlist
   playback-controls
```

The cover and the seekbar are already there, so the default bar shows both twice. With the
mini bar:

```
splitter style=thin
 waveform-seekbar
 splitter vertical style=thin
  albumart type="front cover"
  splitter style=thin
   playlist
   mini-playback-controls
```

The indentation matters: each extra space puts an element inside the splitter above it.

`waveform-seekbar` is a separate component,
[Waveform Seekbar](https://github.com/JendaT/fb2k-components-mac-suite#waveform-seekbar).
Without it, leave that line out.

To remove the mini bar, change the line back to `playback-controls`.

## Changing the height

Drag the divider above the bar. The height can be anything from 36 to 96 pt; it is remembered,
and doesn't change when you resize the window. In a taller bar the buttons get larger, as long
as the format info still fits next to them, and in wide panels the text grows too.

To set an exact height, put it in the layout. The bar then stays at that height and can't be
dragged:

```
mini-playback-controls height=60
```

## Customizing the text

The element takes the same arguments as the default bar, in
[title formatting](https://wiki.hydrogenaudio.org/index.php?title=Foobar2000:Title_Formatting_Reference)
syntax:

| Argument | Default | Shown as |
|---|---|---|
| `format-artist` | `$if2(%artist%,unknown artist)` | Top line on the left |
| `format-title` | `%title%` | Bottom line on the left |
| `format-info` | `$if2(%codec_long%,'['unknown codec']')$crlf()[%bitrate%kbps][ %samplerate%Hz][ %channels%]` | Format info on the right |

`$crlf()` in `format-info` marks where the second line starts. Without it, the text is a
single centered line:

```
mini-playback-controls format-info="%codec%[ %bitrate%kbps]"
```

## Building from source

You need Xcode and the [foobar2000 SDK](https://www.foobar2000.org/SDK) (2025-03-07). Unpack
the SDK into `SDK-2025-03-07` in this folder, or point `FB2K_SDK_PATH` at it, and build its
libraries once:

```bash
SDK=SDK-2025-03-07
for p in pfc/pfc foobar2000/SDK/foobar2000_SDK foobar2000/shared/shared \
         foobar2000/helpers/foobar2000_SDK_helpers \
         foobar2000/foobar2000_component_client/foobar2000_component_client; do
  xcodebuild -project "$SDK/$p.xcodeproj" -configuration Release \
             MACOSX_DEPLOYMENT_TARGET=12.0 build || break
done
```

Then:

```bash
./Scripts/build.sh --install   # build and copy to foobar2000's user-components folder
./Scripts/package.sh           # create dist/foo_mini_playback_controls.fb2k-component
```

Restart foobar2000 after installing.

## License

Copyright (C) 2026 wlo2. Licensed under the [GNU General Public License v3.0](LICENSE).

The build scripts are derived from
[fb2k-components-mac-suite](https://github.com/JendaT/fb2k-components-mac-suite) by Jenda
Legenda (MIT). See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
