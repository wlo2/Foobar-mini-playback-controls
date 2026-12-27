// Copyright (C) 2026 wlo2
// SPDX-License-Identifier: GPL-3.0-only

//
//  Main.mm
//  foo_jl_mini_playback_controls
//
//  Component registration and entry point
//

#include "../fb2k_sdk.h"
#include "../version.h"
#import "../UI/MiniPlaybackControlsController.h"

DECLARE_COMPONENT_VERSION(
    "Mini Playback Controls",
    MINI_PLAYBACK_CONTROLS_VERSION,
    "Mini Playback Controls for foobar2000 macOS\n\n"
    "Layout element: mini-playback-controls\n\n"
    "Features:\n"
    "- The default playback-controls bar without album art, seekbar and time\n"
    "- Compact fixed-height bar that keeps the default look\n"
    "- Artist and title, previous / play-pause / next, volume slider\n"
    "- Format info in two lines: codec, then bitrate, sample rate and channels\n"
    "- Play / pause always centered; adapts to narrow panels\n"
    "- Custom text via format-title, format-artist and format-info\n\n"
    "Author: wlo2\n"
    "Source: https://github.com/wlo2/Foobar-mini-playback-controls\n"
    "License: GNU General Public License v3.0\n\n"
    "gggggJJJJJJJJJJJJJEEEEEEEBBBBbbbBDDDDDDDDdddddddDDDDT Industries 2026"
);

// Validate bundle filename
VALIDATE_COMPONENT_FILENAME("foo_jl_mini_playback_controls.component");

namespace {

// {71A9BDD9-0B24-4225-87B3-FC06EA28FCBE}
static const GUID g_guid_mini_playback_controls =
    {0x71a9bdd9, 0x0b24, 0x4225, {0x87, 0xb3, 0xfc, 0x06, 0xea, 0x28, 0xfc, 0xbe}};

class mini_playback_controls_ui_element : public ui_element_mac {
public:
    service_ptr instantiate(service_ptr arg) override {
        @autoreleasepool {
            NSDictionary<NSString *, NSString *> *params = nil;

            if (arg.is_valid()) {
                id obj = fb2k::unwrapNSObject(arg);
                if ([obj isKindOfClass:[NSDictionary class]]) {
                    params = (NSDictionary<NSString *, NSString *> *)obj;
                }
            }

            MiniPlaybackControlsController *controller =
                [[MiniPlaybackControlsController alloc] initWithParameters:params];
            return fb2k::wrapNSObject(controller);
        }
    }

    bool match_name(const char *name) override {
        return strcmp(name, "mini-playback-controls") == 0 ||
               strcmp(name, "mini_playback_controls") == 0 ||
               strcmp(name, "Mini Playback Controls") == 0 ||
               strcmp(name, "foo_jl_mini_playback_controls") == 0 ||
               strcmp(name, "jl_mini_playback_controls") == 0;
    }

    fb2k::stringRef get_name() override {
        return fb2k::makeString("Mini Playback Controls");
    }

    GUID get_guid() override {
        return g_guid_mini_playback_controls;
    }
};

FB2K_SERVICE_FACTORY(mini_playback_controls_ui_element);

} // anonymous namespace
