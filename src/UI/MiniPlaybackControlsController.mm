// Copyright (C) 2026 wlo2
// SPDX-License-Identifier: GPL-3.0-only

//
//  MiniPlaybackControlsController.mm
//  foo_jl_mini_playback_controls
//

#import "MiniPlaybackControlsController.h"
#import "MiniPlaybackControlsView.h"
#import "../Core/MiniPlaybackControlsConfig.h"

#pragma mark - Live instance registry

// Weak set of every panel currently alive, so playback callbacks can update all
// of them. Entries zero themselves out on dealloc. Main thread only.
static NSHashTable<MiniPlaybackControlsController *> *s_liveControllers = nil;

@interface MiniPlaybackControlsController () <MiniPlaybackControlsViewDelegate>
@property (nonatomic, strong) MiniPlaybackControlsView *controlsView;
@end

@implementation MiniPlaybackControlsController {
    // Compiled once at init; titleformat objects are immutable and thread-safe to render.
    titleformat_object::ptr _titleScript;
    titleformat_object::ptr _artistScript;
    titleformat_object::ptr _infoScript;
}

+ (NSHashTable<MiniPlaybackControlsController *> *)liveControllers {
    if (s_liveControllers == nil) {
        s_liveControllers = [NSHashTable weakObjectsHashTable];
    }
    return s_liveControllers;
}

- (instancetype)initWithParameters:(nullable NSDictionary<NSString *, NSString *> *)params {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        [self compileScriptsWithParameters:params];
        [[MiniPlaybackControlsController liveControllers] addObject:self];
    }
    return self;
}

#pragma mark - Titleformat

/// Resolves a format string: layout argument, then configStore, then the stock default.
- (std::string)resolveFormatFromParams:(nullable NSDictionary<NSString *, NSString *> *)params
                                   key:(NSString *)key
                             configured:(const std::string &)configured {
    NSString *value = params[key];
    if ([value isKindOfClass:[NSString class]] && value.length > 0) {
        return std::string(value.UTF8String);
    }
    return configured;
}

- (void)compileScriptsWithParameters:(nullable NSDictionary<NSString *, NSString *> *)params {
    @autoreleasepool {
        try {
            auto compiler = titleformat_compiler::get();

            const std::string title = [self resolveFormatFromParams:params
                                                                key:@"format-title"
                                                         configured:mini_playback_controls_config::getFormatTitle()];
            const std::string artist = [self resolveFormatFromParams:params
                                                                 key:@"format-artist"
                                                          configured:mini_playback_controls_config::getFormatArtist()];
            const std::string info = [self resolveFormatFromParams:params
                                                               key:@"format-info"
                                                        configured:mini_playback_controls_config::getFormatInfo()];

            compiler->compile_safe(_titleScript, title.c_str());
            compiler->compile_safe(_artistScript, artist.c_str());
            compiler->compile_safe(_infoScript, info.c_str());
        } catch (...) {
            console::error("[MiniPlaybackControls] Failed to compile titleformat scripts");
        }
    }
}

#pragma mark - View lifecycle

- (void)loadView {
    self.controlsView = [[MiniPlaybackControlsView alloc] initWithFrame:NSMakeRect(0, 0, 480, kMiniPlaybackControlsBarHeight)];
    self.controlsView.delegate = self;

    // Fixed-height bar, like stock: the splitter gives the rest to its neighbours.
    // Just below required, so an unusual layout wins instead of logging a conflict.
    // Width stays unconstrained and never blocks a column resize.
    NSLayoutConstraint *height =
        [self.controlsView.heightAnchor constraintEqualToConstant:kMiniPlaybackControlsBarHeight];
    height.priority = NSLayoutPriorityRequired - 1;
    height.active = YES;

    self.view = self.controlsView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self refreshPlaybackState];
    [self refreshTrackInfo];
}

- (void)viewWillAppear {
    [super viewWillAppear];
    // A panel can be re-shown (tab switch) after state changed while hidden.
    [self refreshPlaybackState];
    [self refreshTrackInfo];
}

#pragma mark - Broadcast

+ (void)forEachController:(void (^)(MiniPlaybackControlsController *))block {
    for (MiniPlaybackControlsController *controller in [self liveControllers].allObjects) {
        block(controller);
    }
}

+ (void)broadcastTrackChanged {
    [self forEachController:^(MiniPlaybackControlsController *c) {
        [c refreshPlaybackState];
        [c refreshTrackInfo];
    }];
}

+ (void)broadcastPlaybackStateChanged {
    [self forEachController:^(MiniPlaybackControlsController *c) {
        [c refreshPlaybackState];
    }];
}

+ (void)broadcastVolumeChanged:(float)volumeDB {
    [self forEachController:^(MiniPlaybackControlsController *c) {
        [c refreshVolume:volumeDB];
    }];
}

#pragma mark - Refresh

- (void)refreshTrackInfo {
    @autoreleasepool {
        try {
            auto pc = playback_control::get();

            if (!pc->is_playing()) {
                [self.controlsView showNotPlaying];
                return;
            }

            [self.controlsView setTitleText:[self renderScript:_titleScript]
                                 artistText:[self renderScript:_artistScript]];
            [self.controlsView setInfoText:[self renderScript:_infoScript]];
        } catch (...) {
            console::error("[MiniPlaybackControls] Failed to update track info");
        }
    }
}

- (NSString *)renderScript:(titleformat_object::ptr)script {
    if (!script.is_valid()) return @"";
    try {
        auto pc = playback_control::get();
        pfc::string8 result;
        if (!pc->playback_format_title(NULL, result, script, NULL,
                                       playback_control::display_level_all)) {
            return @"";
        }
        NSString *text = [NSString stringWithUTF8String:result.c_str()];
        return text ?: @"";
    } catch (...) {
        return @"";
    }
}

- (void)refreshPlaybackState {
    @autoreleasepool {
        try {
            auto pc = playback_control::get();
            [self.controlsView setPlaying:pc->is_playing() paused:pc->is_paused()];

            // The dB scale is meaningless in custom volume mode, and the SDK warns
            // against exposing that mode as a free-running slider.
            BOOL sliderUsable = YES;
            auto pc3 = playback_control_v3::tryGet();
            if (pc3.is_valid() && pc3->custom_volume_is_active()) {
                sliderUsable = NO;
            }
            [self.controlsView setVolumeSliderEnabled:sliderUsable];

            if (sliderUsable) {
                [self.controlsView setVolumeDB:pc->get_volume()];
            }
        } catch (...) {
            console::error("[MiniPlaybackControls] Failed to update playback state");
        }
    }
}

- (void)refreshVolume:(float)volumeDB {
    [self.controlsView setVolumeDB:volumeDB];
}

#pragma mark - MiniPlaybackControlsViewDelegate

- (void)miniControlsViewDidTapPrevious:(MiniPlaybackControlsView *)view {
    try {
        playback_control::get()->previous();
    } catch (...) {
        console::error("[MiniPlaybackControls] previous() failed");
    }
}

- (void)miniControlsViewDidTapPlayPause:(MiniPlaybackControlsView *)view {
    try {
        playback_control::get()->play_or_pause();
    } catch (...) {
        console::error("[MiniPlaybackControls] play_or_pause() failed");
    }
}

- (void)miniControlsViewDidTapNext:(MiniPlaybackControlsView *)view {
    try {
        playback_control::get()->next();
    } catch (...) {
        console::error("[MiniPlaybackControls] next() failed");
    }
}

- (void)miniControlsView:(MiniPlaybackControlsView *)view didChangeVolume:(float)volumeDB {
    try {
        playback_control::get()->set_volume(volumeDB);
    } catch (...) {
        console::error("[MiniPlaybackControls] set_volume() failed");
    }
}

@end
