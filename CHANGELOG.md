# Changelog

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
