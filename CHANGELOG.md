# Changelog

## Unreleased

- Building from source no longer needs Ruby or an Xcode project: `Scripts/build.sh` calls the
  compiler directly. The component file is also about a quarter of its previous size.
- `Scripts/build.sh --debug` works again

## 0.9.2 - 2026-12-28

- The height is now adjustable: drag the divider next to the bar (36 to 96 pt, remembered), or
  set an exact height in the layout with `mini-playback-controls height=60`. The default is
  still 48 pt.
- Taller bars get larger buttons, and larger text where the panel is wide enough

## 0.9.1 - 2026-12-27

- Renamed the component file from `foo_jl_mini_playback_controls` to
  `foo_mini_playback_controls`. The layout element is still `mini-playback-controls`, so
  layouts don't change. If you have 0.9 installed, remove it before installing this version.

## 0.9 - 2026-12-27

First public release.

- Compact playback bar for foobar2000 on macOS: artist and title, transport buttons, format
  info and volume, without the album art, seekbar and time labels of the default bar
- Fonts, spacing and button images match the default bar
- Two-line format info: codec, then bitrate, sample rate and channels
- `format-title`, `format-artist` and `format-info` layout arguments
