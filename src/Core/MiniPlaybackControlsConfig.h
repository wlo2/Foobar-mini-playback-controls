// Copyright (C) 2026 wlo2
// SPDX-License-Identifier: GPL-3.0-only

//
//  MiniPlaybackControlsConfig.h
//  foo_mini_playback_controls
//
//  Configuration storage using fb2k::configStore.
//
//  The three titleformat strings intentionally mirror the stock `playback-controls`
//  element's `format-title` / `format-artist` / `format-info` layout arguments. The
//  only difference is a line break in the format info, which this panel shows as two
//  lines: codec on top, bitrate / sample rate / channels below.
//
//  Resolution order for each format string (highest priority first):
//    1. Layout argument on the element   (e.g. mini-playback-controls format-title="%title%")
//    2. Value stored in fb2k::configStore
//    3. Built-in default below (stock's, plus the line break)
//

#pragma once

#include "../fb2k_sdk.h"
#include <string>

namespace mini_playback_controls_config {

// Configuration key prefix
static const char* const kPrefix = "foo_mini_playback_controls.";

// Configuration keys
static const char* const kFormatTitle  = "format_title";
static const char* const kFormatArtist = "format_artist";
static const char* const kFormatInfo   = "format_info";
static const char* const kBarHeight    = "bar_height";   // last height set by dragging, in points

// Defaults - same fields as the stock `playback-controls` element.
static const char* const kDefaultFormatTitle  = "%title%";
static const char* const kDefaultFormatArtist = "$if2(%artist%,unknown artist)";
static const char* const kDefaultFormatInfo   = 
    "$if2(%codec_long%,'['unknown codec']')$crlf()[%bitrate%kbps][ %samplerate%Hz][ %channels%]";

inline pfc::string8 getFullKey(const char* key) {
    pfc::string8 fullKey;
    fullKey << kPrefix << key;
    return fullKey;
}

inline std::string getConfigString(const char* key, const char* defaultVal) {
    try {
        auto store = fb2k::configStore::get();
        if (!store.is_valid()) return defaultVal;
        fb2k::stringRef result = store->getConfigString(getFullKey(key).c_str(), defaultVal);
        if (result.is_valid()) return result->c_str();
        return defaultVal;
    } catch (...) {
        return defaultVal;
    }
}

inline void setConfigString(const char* key, const std::string& value) {
    try {
        auto store = fb2k::configStore::get();
        if (!store.is_valid()) return;
        store->setConfigString(getFullKey(key).c_str(), value.c_str());
    } catch (...) {
        console::error("[MiniPlaybackControls] Failed to save config string");
    }
}

// Convenience accessors

inline std::string getFormatTitle() {
    return getConfigString(kFormatTitle, kDefaultFormatTitle);
}

inline std::string getFormatArtist() {
    return getConfigString(kFormatArtist, kDefaultFormatArtist);
}

inline std::string getFormatInfo() {
    return getConfigString(kFormatInfo, kDefaultFormatInfo);
}

inline double getBarHeight(double defaultVal) {
    try {
        auto store = fb2k::configStore::get();
        if (!store.is_valid()) return defaultVal;
        return store->getConfigFloat(getFullKey(kBarHeight).c_str(), defaultVal);
    } catch (...) {
        return defaultVal;
    }
}

inline void setBarHeight(double value) {
    try {
        auto store = fb2k::configStore::get();
        if (!store.is_valid()) return;
        store->setConfigFloat(getFullKey(kBarHeight).c_str(), value);
    } catch (...) {
        console::error("[MiniPlaybackControls] Failed to save bar height");
    }
}

} // namespace mini_playback_controls_config
