// Copyright (C) 2026 wlo2
// SPDX-License-Identifier: GPL-3.0-only

//
//  MiniPlaybackControlsView.h
//  foo_mini_playback_controls
//
//  Single-row playback controls view.
//
//  Layout (left to right):
//    [artist / title stack]  [prev][play-pause][next]  [codec / details stack]  [volume slider + label]
//
//  In a taller bar the buttons grow, and the text too where the panel is wide enough.
//  Below the default height only the padding shrinks, so the text stays readable.
//
//  Deliberately omitted vs. the stock element: album art, seekbar, elapsed/remaining time.
//

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

/// Default height of the bar, same as stock, and the range it can be resized to.
extern const CGFloat kMiniPlaybackControlsBarHeight;
extern const CGFloat kMiniPlaybackControlsMinBarHeight;
extern const CGFloat kMiniPlaybackControlsMaxBarHeight;

@class MiniPlaybackControlsView;

@protocol MiniPlaybackControlsViewDelegate <NSObject>
- (void)miniControlsViewDidTapPrevious:(MiniPlaybackControlsView *)view;
- (void)miniControlsViewDidTapPlayPause:(MiniPlaybackControlsView *)view;
- (void)miniControlsViewDidTapNext:(MiniPlaybackControlsView *)view;
- (void)miniControlsView:(MiniPlaybackControlsView *)view didChangeVolume:(float)volumeDB;
@end

@interface MiniPlaybackControlsView : NSView

@property (nonatomic, weak, nullable) id<MiniPlaybackControlsViewDelegate> delegate;

/// Updates the two-line now-playing stack.
- (void)setTitleText:(NSString *)title artistText:(NSString *)artist;

/// Clears the track text and shows "Not playing", as stock does when stopped.
- (void)showNotPlaying;

/// Updates the format info. A line break splits it into two stacked lines; text without
/// one is shown as a single, vertically centered line.
- (void)setInfoText:(nullable NSString *)info;

/// Switches the play/pause glyph. Shows "pause" only while actively playing.
- (void)setPlaying:(BOOL)playing paused:(BOOL)paused;

/// Moves the slider without notifying the delegate (used for external volume changes).
- (void)setVolumeDB:(float)volumeDB;

/// Disables the slider when the output device uses foobar2000's custom volume mode,
/// where the dB scale is meaningless (see playback_control_v3::custom_volume_is_active).
- (void)setVolumeSliderEnabled:(BOOL)enabled;

@end

NS_ASSUME_NONNULL_END
