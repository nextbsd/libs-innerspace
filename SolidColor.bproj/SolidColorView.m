/*
 * SolidColorView: the desktop in one colour (nextbsd/nextbsd#708).
 *
 * One colour for each appearance (NBAppearance, Dark or Light, from
 * Workspace Preferences), each from its own palette: NeXT slate in Dark and
 * Gershwin's grey in Light unless another is chosen. The colours are chosen
 * in Workspace Preferences (its Background tab shows them as circles), which
 * keeps its own copy of these palettes: keep the two in step. The
 * appearance changes at once: Workspace's change notice redraws it. Nothing
 * animates, so it costs nothing while it shows.
 */

#include "SolidColorView.h"

static NSString *const SCDarkKey = @"SolidColorDark";
static NSString *const SCLightKey = @"SolidColorLight";

/* The colours, by name, as the design proposed them: dark ones for Dark,
   light ones for Light. */
typedef struct { const char *name; unsigned rgb; } SCColor;
static const SCColor SCDarkColors[] = {
  { "NeXT slate", 0x2b3440 },
  { "Midnight blue", 0x14233a },
  { "Deep teal", 0x0c2f38 },
  { "Plum", 0x2a1734 },
  { "Forest", 0x13291f },
  { "Black", 0x000000 },
};
static const SCColor SCLightColors[] = {
  { "Gershwin grey", 0x5f6770 },
  { "Steel", 0x7a8591 },
  { "Soft blue", 0x6f8aa6 },
  { "Sand", 0xa59c8c },
};
#define SC_COUNT(a) (sizeof(a) / sizeof((a)[0]))

/* The palette's colour of that name; its first if there is none (also a
   name saved before the palettes were split). */
static unsigned
SCColorNamed(NSString *name, const SCColor *palette, NSUInteger count)
{
  NSUInteger i;

  for (i = 0; i < count; i++)
    if ([name isEqual: [NSString stringWithUTF8String: palette[i].name]])
      return palette[i].rgb;
  return palette[0].rgb;
}

/* Dark unless the appearance in effect is Light: the person's choice,
   else the theme's default. */
static BOOL
SCIsLight(void)
{
  id value = [[NSUserDefaults standardUserDefaults] objectForKey: @"NBAppearance"];

  if (![value isKindOfClass: [NSString class]])
    value = [[[NSClassFromString(@"GSTheme") performSelector: @selector(theme)]
               infoDictionary] objectForKey: @"NBAppearance"];
  return [value isEqual: @"light"];
}

@implementation SolidColorView

- (id)initWithFrame:(NSRect)frame
{
  if ((self = [super initWithFrame: frame]) != nil)
    [[NSDistributedNotificationCenter defaultCenter]
      addObserver: self
         selector: @selector(desktopSettingsChanged:)
             name: @"org.nextbsd.DesktopSettingsChanged"
           object: nil];
  return self;
}

- (void)dealloc
{
  [[NSDistributedNotificationCenter defaultCenter] removeObserver: self];
  [super dealloc];
}

- (BOOL)useBufferedWindow
{
  return NO;
}

- (BOOL)isBoringScreenSaver
{
  return NO;
}

- (BOOL)isOpaque
{
  return YES;
}

/* Nothing moves: a long delay keeps the host's timer quiet. */
- (NSTimeInterval)animationDelayTime
{
  return 5.0;
}

- (NSString *)windowTitle
{
  return @"Solid Color";
}

- (NSColor *)currentColor
{
  BOOL light = SCIsLight();
  NSString *name = [[NSUserDefaults standardUserDefaults]
                     stringForKey: light ? SCLightKey : SCDarkKey];
  unsigned rgb = light ? SCColorNamed(name, SCLightColors, SC_COUNT(SCLightColors))
                       : SCColorNamed(name, SCDarkColors, SC_COUNT(SCDarkColors));

  return [NSColor colorWithCalibratedRed: ((rgb >> 16) & 255) / 255.0
                                   green: ((rgb >> 8) & 255) / 255.0
                                    blue: (rgb & 255) / 255.0
                                   alpha: 1.0];
}

- (void)drawRect:(NSRect)rect
{
  [[self currentColor] set];
  NSRectFill(rect);
}

- (void)oneStep
{
}

/* Dark or Light changed in Workspace Preferences. */
- (void)desktopSettingsChanged:(NSNotification *)note
{
  if (![[[note userInfo] objectForKey: @"key"] isEqual: @"NBAppearance"])
    return;
  [[NSUserDefaults standardUserDefaults] synchronize];
  [self setNeedsDisplay: YES];
}

@end
