// Copyright (C) 2026 wlo2
// SPDX-License-Identifier: GPL-3.0-only

//
//  MiniPlaybackControlsView.mm
//  foo_mini_playback_controls
//

#import "MiniPlaybackControlsView.h"

#include <foobar2000/helpers/VolumeMap.h>

#pragma mark - Metrics
//
// Taken from the constraints in stock's FB2KPlaybackControlsBar.nib
// (foobar2000 2.26.5), so the row lines up with the element it replaces.
// These are the sizes at the default bar height; -layout enlarges some of them in taller bars.
//

const CGFloat kMiniPlaybackControlsBarHeight    = 48.0;  // 8 + 32 + 8
const CGFloat kMiniPlaybackControlsMinBarHeight = 36.0;  // 2 + 32 + 2
const CGFloat kMiniPlaybackControlsMaxBarHeight = 96.0;  // double size

namespace {

constexpr CGFloat kPadding        = 8.0;    // panel inset and gap between groups
constexpr CGFloat kButtonSize     = 32.0;
constexpr CGFloat kLineHeight     = 16.0;   // one line of 13pt system text
constexpr CGFloat kSliderHeight   = 21.0;
constexpr CGFloat kVolumeWidth    = 100.0;
constexpr CGFloat kVolumeCaption  = 11.0;   // height of the 9pt "volume" caption
constexpr CGFloat kFontSize       = 13.0;
constexpr CGFloat kCaptionSize    = 9.0;

constexpr CGFloat kTransportWidth = kButtonSize * 3 + kPadding * 2;

// Texts narrower than this say nothing useful, so they are hidden instead.
constexpr CGFloat kMinTextWidth   = 24.0;
constexpr CGFloat kMinInfo        = 48.0;

// Room the format info keeps as the buttons grow: fits "4608kbps 192000Hz stereo".
constexpr CGFloat kFullInfoWidth  = 172.0;

// The play triangle's visual weight sits left of its center, so evenly spaced buttons
// look uneven. Shifting it right balances the gaps; the pause glyph is symmetric.
constexpr CGFloat kPlayGlyphNudge = 2.0;

// NSTextField draws its text 2pt inside its frame on both sides.
constexpr CGFloat kLabelInset     = 2.0;

/// Frame for a one-line label whose *text* spans `x` .. `x + width`.
NSRect labelFrame(CGFloat x, CGFloat y, CGFloat width, CGFloat height) {
    return NSMakeRect(x - kLabelInset, y, width + kLabelInset * 2.0, height);
}

} // namespace

#pragma mark -

@interface MiniPlaybackControlsView ()

@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *artistLabel;
@property (nonatomic, strong) NSTextField *idleLabel;     // "Not playing"
@property (nonatomic, strong) NSTextField *codecLabel;    // upper info line, e.g. "MP3 / CBR"
@property (nonatomic, strong) NSTextField *infoLabel;     // lower info line, or the only one
@property (nonatomic, strong) NSTextField *volumeLabel;
@property (nonatomic, strong) NSButton *previousButton;
@property (nonatomic, strong) NSButton *playPauseButton;
@property (nonatomic, strong) NSButton *nextButton;
@property (nonatomic, strong) NSSlider *volumeSlider;
@property (nonatomic) BOOL idle;
@property (nonatomic) BOOL showsPauseGlyph;
@property (nonatomic) CGFloat fontScale;     // scale the label fonts are currently set for

@end

@implementation MiniPlaybackControlsView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self setupView];
    }
    return self;
}

- (void)setupView {
    // Never limit the enclosing splitter column - see knowledge_base/10_VIEW_SIZING_AND_CONTAINER_CONSTRAINTS.md
    [self setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationVertical];
    [self setContentCompressionResistancePriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self setContentCompressionResistancePriority:1 forOrientation:NSLayoutConstraintOrientationVertical];

    NSFont *textFont = [NSFont systemFontOfSize:kFontSize];
    self.artistLabel = [self makeLabelWithFont:textFont
                                         color:[NSColor secondaryLabelColor]
                                     alignment:NSTextAlignmentNatural];
    self.titleLabel  = [self makeLabelWithFont:textFont
                                         color:[NSColor labelColor]
                                     alignment:NSTextAlignmentNatural];
    self.idleLabel   = [self makeLabelWithFont:textFont
                                         color:[NSColor labelColor]
                                     alignment:NSTextAlignmentNatural];
    self.idleLabel.stringValue = @"Not playing";
    self.codecLabel  = [self makeLabelWithFont:textFont
                                         color:[NSColor secondaryLabelColor]
                                     alignment:NSTextAlignmentCenter];
    self.infoLabel   = [self makeLabelWithFont:textFont
                                         color:[NSColor labelColor]
                                     alignment:NSTextAlignmentCenter];
    self.volumeLabel = [self makeLabelWithFont:[NSFont systemFontOfSize:kCaptionSize]
                                         color:[NSColor labelColor]
                                     alignment:NSTextAlignmentCenter];
    self.volumeLabel.stringValue = @"volume";
    self.idle = YES;
    self.fontScale = 1.0;

    self.previousButton  = [self makeTransportButtonWithImage:[self stockImage:@"btn-prev256" fallbackSymbol:@"backward.fill"]
                                           accessibilityLabel:@"Previous"
                                                       action:@selector(previousClicked:)];
    self.playPauseButton = [self makeTransportButtonWithImage:[self stockImage:@"btn-play256" fallbackSymbol:@"play.fill"]
                                           accessibilityLabel:@"Play"
                                                       action:@selector(playPauseClicked:)];
    self.nextButton      = [self makeTransportButtonWithImage:[self stockImage:@"btn-next256" fallbackSymbol:@"forward.fill"]
                                           accessibilityLabel:@"Next"
                                                       action:@selector(nextClicked:)];

    // Slider works in VolumeMap's normalized 0..1 space; dB conversion happens on the way in/out.
    self.volumeSlider = [[NSSlider alloc] initWithFrame:NSZeroRect];
    self.volumeSlider.minValue = 0.0;
    self.volumeSlider.maxValue = 1.0;
    self.volumeSlider.continuous = YES;
    self.volumeSlider.target = self;
    self.volumeSlider.action = @selector(volumeSliderChanged:);
    self.volumeSlider.controlSize = NSControlSizeSmall;
    self.volumeSlider.accessibilityLabel = @"Volume";

    for (NSView *v in @[self.artistLabel, self.titleLabel, self.idleLabel, self.codecLabel, self.infoLabel,
                        self.volumeLabel, self.previousButton, self.playPauseButton,
                        self.nextButton, self.volumeSlider]) {
        [self addSubview:v];
    }
}

- (NSTextField *)makeLabelWithFont:(NSFont *)font color:(NSColor *)color alignment:(NSTextAlignment)alignment {
    NSTextField *label = [NSTextField labelWithString:@""];
    label.font = font;
    label.textColor = color;
    label.alignment = alignment;
    label.usesSingleLineMode = YES;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.drawsBackground = NO;
    label.bordered = NO;
    label.editable = NO;
    label.selectable = NO;
    return label;
}

/// Stock's own button artwork, loaded from the running foobar2000 app bundle.
/// Falls back to an SF Symbol if a future version renames or drops the image.
- (NSImage *)stockImage:(NSString *)name fallbackSymbol:(NSString *)symbolName {
    NSImage *image = [NSImage imageNamed:name];
    if (image) return image;

    NSImage *symbol = [NSImage imageWithSystemSymbolName:symbolName accessibilityDescription:nil];
    return [symbol imageWithSymbolConfiguration:
            [NSImageSymbolConfiguration configurationWithPointSize:20.0 weight:NSFontWeightRegular]];
}

- (NSButton *)makeTransportButtonWithImage:(NSImage *)image
                        accessibilityLabel:(NSString *)axLabel
                                    action:(SEL)action {
    NSButton *button = [NSButton buttonWithImage:image target:self action:action];
    button.bordered = NO;
    button.imagePosition = NSImageOnly;
    button.imageScaling = NSImageScaleProportionallyDown;
    button.accessibilityLabel = axLabel;
    return button;
}

#pragma mark - Sizing

- (NSSize)intrinsicContentSize {
    // Fill whatever the layout container gives us; never impose a minimum on it.
    return NSMakeSize(NSViewNoIntrinsicMetric, NSViewNoIntrinsicMetric);
}

- (BOOL)isFlipped {
    return NO;
}

#pragma mark - Manual layout
//
// Frame-based layout rather than Auto Layout: a single row that has to degrade
// gracefully down to a few pixels wide, without ever producing an unsatisfiable
// constraint or resisting the splitter's resize.
//
- (void)layout {
    [super layout];

    const CGFloat width = NSWidth(self.bounds);
    const CGFloat height = NSHeight(self.bounds);

    // A taller bar gets larger buttons, as long as the full format info still fits next to
    // them. The text grows too if there is room left beside the largest buttons, so making
    // the bar taller never cuts off format info that was visible before.
    const CGFloat sideWidth = width / 2.0 - kPadding * 3.0 - kVolumeWidth;
    const CGFloat maxScale = MAX(1.0, MIN(kMiniPlaybackControlsMaxBarHeight / kMiniPlaybackControlsBarHeight,
                                          (sideWidth - kFullInfoWidth) / (kTransportWidth / 2.0)));
    const CGFloat maxTextScale = (sideWidth - kTransportWidth / 2.0 * maxScale) / kFullInfoWidth;
    const CGFloat scale = MAX(1.0, MIN(height / kMiniPlaybackControlsBarHeight, maxScale));
    const CGFloat textScale = MAX(1.0, MIN(scale, maxTextScale));
    [self applyFontScale:textScale];

    const CGFloat buttonSize     = floor(kButtonSize * scale);
    const CGFloat buttonGap      = floor(kPadding * scale);
    const CGFloat transportWidth = buttonSize * 3.0 + buttonGap * 2.0;
    const CGFloat lineHeight     = round(kLineHeight * textScale);
    const CGFloat captionHeight  = round(kVolumeCaption * textScale);

    // Each block is centered vertically on its own.
    const CGFloat buttonY = floor((height - buttonSize) / 2.0);
    const CGFloat textY   = floor((height - lineHeight * 2.0) / 2.0);
    const CGFloat singleY = floor((height - lineHeight) / 2.0);
    const CGFloat volumeY = floor((height - captionHeight - kSliderHeight) / 2.0);

    // Transport buttons: play/pause sits at the panel's center, as in stock. When the
    // volume block needs the room, they slide left; if even that is not enough, the
    // volume block goes away. The buttons themselves are never dropped.
    CGFloat transportX = floor((width - transportWidth) / 2.0);
    const CGFloat maxTransportX = width - kPadding - kVolumeWidth - kPadding - transportWidth;
    const BOOL showVolume = (maxTransportX >= kPadding);
    if (showVolume) transportX = MIN(transportX, maxTransportX);
    transportX = MAX(0.0, transportX);

    CGFloat bx = transportX;
    for (NSButton *button in @[self.previousButton, self.playPauseButton, self.nextButton]) {
        const CGFloat nudge =
            (button == self.playPauseButton && !self.showsPauseGlyph) ? round(kPlayGlyphNudge * scale) : 0.0;
        button.frame = NSMakeRect(bx + nudge, buttonY, buttonSize, buttonSize);
        bx += buttonSize + buttonGap;
    }

    // Now playing: artist over title, from the left edge up to the buttons.
    const CGFloat textWidth = MAX(0.0, transportX - kPadding * 2.0);
    const BOOL showText = (textWidth >= kMinTextWidth);
    self.artistLabel.frame = labelFrame(kPadding, textY + lineHeight, textWidth, lineHeight);
    self.titleLabel.frame  = labelFrame(kPadding, textY, textWidth, lineHeight);
    self.idleLabel.frame   = labelFrame(kPadding, singleY, textWidth, lineHeight);
    self.artistLabel.hidden = !showText || self.idle;
    self.titleLabel.hidden  = !showText || self.idle;
    self.idleLabel.hidden   = !showText || !self.idle;

    // Volume block at the right edge: slider with its caption underneath.
    const CGFloat volumeX = width - kPadding - kVolumeWidth;
    self.volumeLabel.frame  = NSMakeRect(volumeX, volumeY, kVolumeWidth, captionHeight);
    self.volumeSlider.frame = NSMakeRect(volumeX, volumeY + captionHeight, kVolumeWidth, kSliderHeight);
    self.volumeLabel.hidden  = !showVolume;
    self.volumeSlider.hidden = !showVolume;

    // Format info: codec over details, centered between the buttons and the volume block.
    const CGFloat infoX = transportX + transportWidth + kPadding;
    const CGFloat infoWidth = MAX(0.0, volumeX - kPadding - infoX);
    const BOOL showInfo = showVolume && infoWidth >= kMinInfo;
    const BOOL twoLines = self.codecLabel.stringValue.length > 0;
    self.codecLabel.frame = labelFrame(infoX, textY + lineHeight, infoWidth, lineHeight);
    self.infoLabel.frame  = labelFrame(infoX, twoLines ? textY : singleY, infoWidth, lineHeight);
    self.codecLabel.hidden = !showInfo || !twoLines;
    self.infoLabel.hidden  = !showInfo;
}

/// Resizes the label fonts, only when the scale has actually changed.
- (void)applyFontScale:(CGFloat)scale {
    if (scale == self.fontScale) return;
    self.fontScale = scale;

    NSFont *textFont = [NSFont systemFontOfSize:kFontSize * scale];
    for (NSTextField *label in @[self.artistLabel, self.titleLabel, self.idleLabel,
                                 self.codecLabel, self.infoLabel]) {
        label.font = textFont;
    }
    self.volumeLabel.font = [NSFont systemFontOfSize:kCaptionSize * scale];
}

#pragma mark - Public updates

- (void)setTitleText:(NSString *)title artistText:(NSString *)artist {
    self.titleLabel.stringValue = title ?: @"";
    self.artistLabel.stringValue = artist ?: @"";
    self.idle = NO;
    self.needsLayout = YES;
}

- (void)showNotPlaying {
    self.titleLabel.stringValue = @"";
    self.artistLabel.stringValue = @"";
    [self setInfoText:nil];
    self.idle = YES;
    self.needsLayout = YES;
}

- (void)setInfoText:(NSString *)info {
    // Fields missing from the file leave empty lines or stray spaces behind; drop those.
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (NSString *line in [info ?: @"" componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (trimmed.length > 0) [lines addObject:trimmed];
    }

    NSString *codec = @"";
    if (lines.count > 1) {
        codec = lines.firstObject;
        [lines removeObjectAtIndex:0];
    }
    self.codecLabel.stringValue = codec;
    self.infoLabel.stringValue = [lines componentsJoinedByString:@" "];
    self.needsLayout = YES;
}

- (void)setPlaying:(BOOL)playing paused:(BOOL)paused {
    const BOOL showPauseGlyph = (playing && !paused);
    self.showsPauseGlyph = showPauseGlyph;
    self.needsLayout = YES;
    NSString *axLabel = showPauseGlyph ? @"Pause" : @"Play";

    self.playPauseButton.image = showPauseGlyph
        ? [self stockImage:@"btn-pause256" fallbackSymbol:@"pause.fill"]
        : [self stockImage:@"btn-play256" fallbackSymbol:@"play.fill"];
    self.playPauseButton.accessibilityLabel = axLabel;
}

- (void)setVolumeDB:(float)volumeDB {
    self.volumeSlider.doubleValue = VolumeMap::DBToSlider(volumeDB);
    [self updateVolumeTooltip:volumeDB];
}

- (void)setVolumeSliderEnabled:(BOOL)enabled {
    self.volumeSlider.enabled = enabled;
    if (!enabled) {
        self.volumeSlider.toolTip = @"Output device uses its own volume control";
    }
    // When enabling, the tooltip is restored by the next -setVolumeDB:.
}

- (void)updateVolumeTooltip:(float)volumeDB {
    if (!self.volumeSlider.enabled) return;
    if (volumeDB <= -100.0f) {
        self.volumeSlider.toolTip = @"Muted";
    } else {
        self.volumeSlider.toolTip = [NSString stringWithFormat:@"%.1f dB", volumeDB];
    }
}

#pragma mark - Actions

- (void)previousClicked:(id)sender {
    [self.delegate miniControlsViewDidTapPrevious:self];
}

- (void)playPauseClicked:(id)sender {
    [self.delegate miniControlsViewDidTapPlayPause:self];
}

- (void)nextClicked:(id)sender {
    [self.delegate miniControlsViewDidTapNext:self];
}

- (void)volumeSliderChanged:(id)sender {
    const float db = (float)VolumeMap::SliderToDB2(self.volumeSlider.doubleValue);
    [self updateVolumeTooltip:db];
    [self.delegate miniControlsView:self didChangeVolume:db];
}

@end
