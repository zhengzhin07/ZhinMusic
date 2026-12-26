#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
typedef NS_ENUM(NSInteger,ZMSkin){ZMOriginal, ZMGlass, ZMStudio, ZMBoth};
typedef NS_ENUM(NSInteger,ZMRole){None,Canvas,Navigation,Tabs,Tab,Mini,Chip,Control,Art,Seek,Transport,Backdrop,Clear,Title,WallpaperSource,Play,TabIcon,Song,Album,Queue,Player,Action,Header,SearchBox,Disc,Filter,BarTitle,OverlayText,ChipText,Brand};
#define Studio ((Prefs.mode & ZMStudio)!=0)
#define GlassOn ((Prefs.mode & ZMGlass)!=0)
#define Domain @"ZhinMusic.Unified18"
@interface ZMPreferences : NSObject
@property(nonatomic) ZMSkin mode;
@property(nonatomic) CGFloat intensity;
@property(nonatomic) BOOL effects,floating,vinyl,clearGlass;
@property(nonatomic,strong) UIColor *custom;
@property(nonatomic) NSInteger revision,theme,card;
+ (instancetype)shared;
- (void)save;
- (BOOL)animate;
- (UIColor *)accent;
- (void)reset;
- (void)switchTo:(ZMSkin)mode;
- (void)restore;
@end
#define Prefs ZMPreferences.shared
UIColor *ZMColor(unsigned n);
void ZMStart(void);
void ZMRefresh(void);
void ZMRequest(void);
void ZMShow(UIWindow *w);
BOOL ZMHasPanel(void);
NSString *ZMReport(void);
UIVisualEffectView *ZMGlassPanel(void);
NSArray *ZMChoices(void);
// Studio palettes come first; the plain Liquid Glass palette is always last.
#define ZMThemeCount ((NSInteger)ZMChoices().count-1)
NSArray *ZMPalette(void);
UIColor *ZMP(NSInteger n);
UIColor *ZMInk(ZMRole r);
CGFloat ZMRound(ZMRole r,CGSize size);
UIView *ZMPanel(CGRect rect,ZMRole r);
CALayer *ZMRim(CGRect rect,ZMRole r);
void ZMFloating(UIWindow *window,BOOL visible);
@interface ZM17Surface:UIView @end

void ZMLookAt(UIView *nativeView);
void ZMPrepareLyrics(void);
void ZMFinishLyrics(void);
UIViewController *ZMLyricsController(void);
UIViewController *ZMMenuPage(NSInteger tag);
NSDictionary *ZMNowPlaying(void);
NSUInteger ZMImportedCount(void);
void ZMStartFeatures(void);
NSArray *ZMHistory(void);
NSArray *ZMFavorites(void);
NSArray *ZMHistoryAdd(NSArray *history,NSString *song,NSString *artist,double seconds,BOOL newPlay,double when);
BOOL ZMIsFavorite(NSString *song,NSString *artist);
BOOL ZMToggleFavorite(NSString *song,NSString *artist);
void ZMSleep(NSInteger minutes);
NSString *ZMSleepStatus(void);
BOOL ZMAutoColor(void);
void ZMSetAutoColor(BOOL on);
UIColor *ZMArtColor(UIImage *image);
NSData *ZMBackup(void);
BOOL ZMRestore(NSData *data);
UIViewController *ZMFeaturePage(NSInteger tag);
NSString *ZMRomanize(NSString *line);
NSInteger ZMLyricSize(void);
void ZMClearImports(void);
NSString *ZMSavedLyrics(id entry,double duration);
NSArray *ZMStoreLyrics(id entry,NSString *lrc,double duration);
NSArray *ZMLines(NSString *lrc);
NSInteger ZMActive(NSArray *lines, double seconds);
NSString *ZMPickLyrics(NSArray *records,NSString *song,NSString *artist,double duration);
