// Copyright (C) 2026 wlo2
// SPDX-License-Identifier: GPL-3.0-only

//
//  PlaybackCallbacks.mm
//  foo_jl_mini_playback_controls
//
//  Live updates for every panel. Deliberately does NOT subscribe to
//  flag_on_playback_time: the mini panel has no seekbar and no elapsed/remaining
//  labels, so there is nothing to redraw once per second.
//

#include "../fb2k_sdk.h"
#import "../UI/MiniPlaybackControlsController.h"

namespace {

class MiniPlaybackControlsCallback : public play_callback_static {
public:
    unsigned get_flags() override {
        return flag_on_playback_new_track |
               flag_on_playback_stop |
               flag_on_playback_pause |
               flag_on_playback_edited |
               flag_on_playback_dynamic_info |
               flag_on_playback_dynamic_info_track |
               flag_on_volume_change;
    }

    void on_playback_new_track(metadb_handle_ptr) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            [MiniPlaybackControlsController broadcastTrackChanged];
        });
    }

    void on_playback_stop(play_control::t_stop_reason) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            [MiniPlaybackControlsController broadcastTrackChanged];
        });
    }

    void on_playback_pause(bool) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            [MiniPlaybackControlsController broadcastPlaybackStateChanged];
        });
    }

    void on_playback_edited(metadb_handle_ptr) override {
        // Tags of the playing track were edited.
        dispatch_async(dispatch_get_main_queue(), ^{
            [MiniPlaybackControlsController broadcastTrackChanged];
        });
    }

    void on_playback_dynamic_info(const file_info &) override {
        // Technical info changed (e.g. VBR bitrate) - refreshes the format line.
        dispatch_async(dispatch_get_main_queue(), ^{
            [MiniPlaybackControlsController broadcastTrackChanged];
        });
    }

    void on_playback_dynamic_info_track(const file_info &) override {
        // Stream title changed.
        dispatch_async(dispatch_get_main_queue(), ^{
            [MiniPlaybackControlsController broadcastTrackChanged];
        });
    }

    void on_volume_change(float newVolume) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            [MiniPlaybackControlsController broadcastVolumeChanged:newVolume];
        });
    }

    // Subscribed flags above do not include these, but the interface requires them.
    void on_playback_starting(play_control::t_track_command, bool) override {}
    void on_playback_seek(double) override {}
    void on_playback_time(double) override {}
};

FB2K_SERVICE_FACTORY(MiniPlaybackControlsCallback);

} // anonymous namespace
