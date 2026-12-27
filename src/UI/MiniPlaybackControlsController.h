// Copyright (C) 2026 wlo2
// SPDX-License-Identifier: GPL-3.0-only

//
//  MiniPlaybackControlsController.h
//  foo_jl_mini_playback_controls
//

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface MiniPlaybackControlsController : NSViewController

/// @param params layout arguments for this element instance. Recognised keys:
///        `format-title`, `format-artist`, `format-info` (same names as stock).
- (instancetype)initWithParameters:(nullable NSDictionary<NSString *, NSString *> *)params;

#pragma mark - Broadcast to every live panel
//
// Every instantiated panel is tracked, so a layout with more than one
// mini-playback-controls element keeps all of them in sync. Must be called
// on the main thread.
//
+ (void)broadcastTrackChanged;
+ (void)broadcastPlaybackStateChanged;
+ (void)broadcastVolumeChanged:(float)volumeDB;

#pragma mark - Per-instance refresh

- (void)refreshTrackInfo;
- (void)refreshPlaybackState;
- (void)refreshVolume:(float)volumeDB;

@end

NS_ASSUME_NONNULL_END
