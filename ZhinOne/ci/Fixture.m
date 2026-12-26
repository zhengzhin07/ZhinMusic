#import "../ZM.h"
#import <UIKit/UIGestureRecognizerSubclass.h>
#define SIMPLE(N,C) @interface N:C @end @implementation N @end
#define LAYOUT(N) @interface N:UIView @end @implementation N -(void)layoutSubviews{[super layoutSubviews];} @end
SIMPLE(YTMContentView,UIView)
SIMPLE(YTMMusicResponsiveListItemCell,UICollectionViewCell)
SIMPLE(YTMLightweightMusicTwoRowItemCell,UICollectionViewCell)
SIMPLE(YTMActionRowView,UIView)
SIMPLE(YTMPlayerHeaderView,UIView)
SIMPLE(YTMQueueHeaderReusableView,UIView)
SIMPLE(YTMPlayerCarouselCell,UIView)
SIMPLE(YTMSearchBarViewV2,UIView)
SIMPLE(YTMBrowseContainerView,UIView)
SIMPLE(YTMGradientBackgroundView,UIView)
SIMPLE(YTMChipCloudScrollableChipView,UIButton)
SIMPLE(YTLightweightAsyncCollectionView,UIScrollView)
SIMPLE(YTLightweightBrowseBackgroundView,UIView)
SIMPLE(YTMPlaylistPanelVideoCell,UICollectionViewCell)
SIMPLE(YTLightweightSwipeContentScrollView,UIScrollView)
SIMPLE(YTImageView,UIView)
SIMPLE(YTFormattedStringLabel,UILabel)
SIMPLE(MDCFloatingButton,UIButton)
SIMPLE(YTMStoryboardScrubber,UIControl)
SIMPLE(QTMButton,UIButton)
SIMPLE(YTQTMButton,UIButton)
SIMPLE(YTMAccountView,UIView)
@interface YTMNowPlayingView:UIView
@property(nonatomic,strong) UILabel *titleLabel,*bylineLabel;
@property(nonatomic) double mediaTime,totalTime;
@end
@implementation YTMNowPlayingView @end
@interface ZM18Words:UIView
@property(nonatomic,readonly) NSInteger current;
@property(nonatomic,readonly) NSArray *lines;
-(void)tick;
@end
SIMPLE(YTMPlayerControlsView,UIView)
SIMPLE(YTMPlayButton,UIControl)
LAYOUT(YTMMiniPlayerView)
LAYOUT(YTMWatchView)
LAYOUT(YTPivotBarView)
LAYOUT(YTPivotBarItemView)
LAYOUT(YTMNavigationBarView)
@interface HostApp:UIResponder<UIApplicationDelegate>@end
@implementation HostApp @end
@interface LiveHost:UIResponder<UIWindowSceneDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic,strong) UIView *root,*feed,*mini,*tab,*nav,*thumb,*watch,*blocked,*wall,*full,*controls,*button,*progress,*song,*album,*queue,*action,*search,*art,*list;
@property(nonatomic,strong) UIButton *play;
@property(nonatomic,strong) NSMutableString *log;
@property(nonatomic) BOOL started,failed;
@property(nonatomic) NSInteger taps;
@end
static void waitFor(double secs,dispatch_block_t f){dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(secs*NSEC_PER_SEC)),dispatch_get_main_queue(),f);}
static UIView *add(UIView *parent,Class cls,CGFloat x,CGFloat y,CGFloat w,CGFloat h){
    UIView *v=[[cls alloc] initWithFrame:CGRectMake(x,y,w,h)];[parent addSubview:v];return v;
}
static UILabel *title(UIView *parent,NSString *s,CGFloat x,CGFloat y,CGFloat w,CGFloat h,CGFloat size,BOOL bold){
    UILabel *l=(UILabel *)add(parent,YTFormattedStringLabel.class,x,y,w,h);
    l.text=s;l.textColor=bold?UIColor.whiteColor:ZMColor(0xbdc0cb);
    l.font=[UIFont systemFontOfSize:size weight:bold?UIFontWeightBold:UIFontWeightMedium];return l;
}
static UIButton *icon(UIView *parent,Class cls,NSString *name,CGFloat x,CGFloat y,CGFloat w,CGFloat h){
    UIButton *b=(UIButton *)add(parent,cls,x,y,w,h);
    [b setImage:[UIImage systemImageNamed:name] forState:UIControlStateNormal];b.tintColor=UIColor.whiteColor;return b;
}
static UIImage *cover(int i){
    UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(400,400)];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context){
        CGContextRef ctx=context.CGContext;
        unsigned colors[][3]={{0x1e1f58,0xfa857e,0x221738},{0x052e44,0x71dbc5,0x092536},{0x472343,0xe8808c,0x331a46},{0x382f54,0x839cf2,0x131e43},{0x8e4829,0xffcf7c,0x341b17},{0x283d4a,0x9ad7ab,0x0a231e}};
        unsigned *c=colors[i%6];
        NSArray *rgb=@[(id)ZMColor(c[0]).CGColor,(id)ZMColor(c[1]).CGColor];
        CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
        CGGradientRef grad=CGGradientCreateWithColors(space,(__bridge CFArrayRef)rgb,NULL);
        CGContextDrawLinearGradient(ctx,grad,CGPointZero,CGPointMake(100,310),kCGGradientDrawsAfterEndLocation);
        CGGradientRelease(grad);CGColorSpaceRelease(space);
        [ZMColor(0xffe2b5) setFill];CGFloat r=90+(i%3)*26;CGContextFillEllipseInRect(ctx,CGRectMake(50+(i*183)%200,80+(i*19)%56,r,r));
        for(int layer=0;layer<7;layer++){
            [[ZMColor(c[2]) colorWithAlphaComponent:.25+.1*layer] setFill];
            CGContextMoveToPoint(ctx,0,400);
            for(int x=0;x<=400;x+=2)CGContextAddLineToPoint(ctx,x,202+layer*25+sin(i+x*.017+layer*1.3)*28+cos(x*.045+layer)*8);
            CGContextAddLineToPoint(ctx,400,400);CGContextFillPath(ctx);
        }
        for(int j=0;j<53;j++){
            [[UIColor.whiteColor colorWithAlphaComponent:.42] setFill];CGContextFillEllipseInRect(ctx,CGRectMake((j*71+22)%400,(j*j*97)%130,2,2));
        }
    }];
}
static void picture(UIView *parent,int i,CGFloat x,CGFloat y,CGFloat s){
    UIImageView *im=(UIImageView *)add(parent,UIImageView.class,x,y,s,s);im.image=cover(i);im.layer.cornerRadius=7;im.clipsToBounds=YES;
}
static UIView *findTag(UIView *root,NSInteger tag){
    if(root.tag==tag)return root;
    for(UIView *v in root.subviews){UIView *a=findTag(v,tag);if(a)return a;}
    return nil;
}
static NSInteger count(UIView *parent,NSString *key){
    NSInteger n=0;for(UIView *v in parent.subviews)if([v.accessibilityIdentifier isEqual:key])n++;
    for(CALayer *l in parent.layer.sublayers)if([l.name isEqual:key])n++;
    return n;
}
static NSString *docs(NSString *file){return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES).firstObject stringByAppendingPathComponent:file];}
@implementation LiveHost
- (void)check:(BOOL)pass label:(NSString *)name{
    if(!pass)self.failed=YES;
    [self.log appendFormat:@"%@ %@\n",pass?@"OK":@"FAIL",name];
}
- (void)snap:(NSString *)name{
    BOOL menu=[name hasSuffix:@"Menu"];
    UIView *v=menu?self.window:self.root;
    UIGraphicsImageRendererFormat *format=UIGraphicsImageRendererFormat.defaultFormat;format.scale=2;format.opaque=YES;
    UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:v.bounds.size format:format];
    UIImage *shot=[r imageWithActions:^(UIGraphicsImageRendererContext *ctx){[v drawViewHierarchyInRect:v.bounds afterScreenUpdates:YES];
        if(!menu)for(UIView *k in self.window.subviews)if([k.accessibilityIdentifier isEqual:@"ZM17.knob"])
            [k drawViewHierarchyInRect:[self.root convertRect:k.bounds fromView:k] afterScreenUpdates:YES];}];
    [self check:[UIImageJPEGRepresentation(shot,.9) writeToFile:docs([name stringByAppendingString:@".jpg"]) atomically:YES] label:name];
}
- (void)tap{self.taps++;}
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)opts{
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:[Domain stringByAppendingString:@".seen"]];
    self.log=[NSMutableString stringWithFormat:@"UIKit fixture only · iOS %@ · 390 x 844 pt\n",UIDevice.currentDevice.systemVersion];
    self.window=[[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];self.window.rootViewController=[UIViewController new];
    UIView *host=self.window.rootViewController.view;host.backgroundColor=UIColor.blackColor;
    self.root=add(host,YTMContentView.class,0,0,390,844);self.root.backgroundColor=ZMColor(0x0b0b0c);
    self.feed=add(self.root,YTMBrowseContainerView.class,0,0,390,762);
    UIView *list=add(self.feed,YTLightweightAsyncCollectionView.class,0,0,390,700);list.backgroundColor=ZMColor(0x111114);
    self.wall=add(list,YTLightweightBrowseBackgroundView.class,0,0,390,414);
    self.wall.backgroundColor=ZMColor(0x191920);self.list=list;
    CAGradientLayer *sky=[CAGradientLayer layer];sky.frame=self.wall.bounds;
    sky.colors=@[(id)ZMColor(0x265668).CGColor,(id)ZMColor(0x37273f).CGColor,(id)ZMColor(0x0f1118).CGColor];[self.wall.layer addSublayer:sky];
    self.nav=add(self.feed,YTMNavigationBarView.class,0,47,390,56);
    title(self.nav,@"ZhinMusic",16,7,222,42,23,YES);
    icon(self.nav,QTMButton.class,@"dot.radiowaves.left.and.right",294,8,40,40);
    icon(self.nav,QTMButton.class,@"magnifyingglass",342,8,40,40);
    for(int i=0;i<3;i++){
        UIButton *b=(UIButton *)add(self.feed,YTMChipCloudScrollableChipView.class,14+i*123,112,114,32);
        b.tag=700+i;[b setTitle:@[@"Thư giãn",@"Tập trung",@"Năng lượng"][i] forState:UIControlStateNormal];
        b.titleLabel.font=[UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    }
    title(list,Studio?@"Tuyển tập bài hát":@"Nghe tiếp",16,155,300,38,24,YES);
    for(int i=0;i<2;i++){
        UICollectionViewCell *c=(UICollectionViewCell *)add(list,YTMLightweightMusicTwoRowItemCell.class,10+186*i,193,184,235);
        if(i==0)self.album=c;
        UIView *art=add(c.contentView,YTImageView.class,11,11,162,162);picture(art,i,0,0,162);
        title(c.contentView,i?@"Chạm vào biển":@"Thành phố mơ",13,176,162,24,16,YES);
        title(c.contentView,i?@"Mộc An":@"An Nhiên",13,200,154,17,13,NO);
    }
    title(list,@"Gợi ý hôm nay",16,433,320,32,22,YES);
    for(int i=0;i<3;i++){
        CGFloat y=468+71*i;
        UICollectionViewCell *c=(UICollectionViewCell *)add(list,YTMMusicResponsiveListItemCell.class,10,y,370,70);
        if(i==0)self.song=c;
        UIView *art=add(c.contentView,YTImageView.class,12,11,48,48);picture(art,i+2,0,0,48);
        title(c.contentView,@[@"Mây tháng tư",@"Bình minh xa",@"Chuyến tàu qua phố"][i],72,10,231,25,16,YES);
        title(c.contentView,@[@"Lam Vũ",@"Mộc An",@"An Nhiên"][i],72,35,196,22,13,NO);
        icon(c.contentView,UIButton.class,@"ellipsis",318,15,40,40);
    }
    self.search=add(self.feed,YTMSearchBarViewV2.class,14,54,356,42);self.search.hidden=YES;
    self.watch=add(self.root,YTMWatchView.class,0,0,390,844);
    self.blocked=add(add(self.watch,YTMAccountView.class,0,240,390,60),YTMMiniPlayerView.class,0,0,390,60);
    UIView *back=add(self.watch,YTMGradientBackgroundView.class,8,690,374,64);
    self.mini=add(back,YTMMiniPlayerView.class,0,0,374,64);
    UIView *track=add(self.mini,UIView.class,0,0,278,63);
    UIView *panel=add(track,YTMPlaylistPanelVideoCell.class,0,0,278,63);
    UIView *inner=add(((UICollectionViewCell *)panel).contentView,YTLightweightSwipeContentScrollView.class,0,0,278,63);
    ((UIScrollView *)inner).contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    self.thumb=add(inner,YTImageView.class,8,8,48,48);
    picture(self.thumb,2,0,0,48);
    title(inner,@"Mây tháng tư",72,10,160,23,15,YES);
    title(inner,@"Lam Vũ",72,32,160,20,13,NO);
    self.play=icon(self.mini,MDCFloatingButton.class,@"pause.fill",278,12,40,40);
    [self.play addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
    icon(self.mini,UIButton.class,@"forward.fill",323,12,40,40);
    self.progress=add(self.mini,YTMStoryboardScrubber.class,0,63,374,1);
    add(self.progress,UIView.class,0,0,132,1).backgroundColor=UIColor.whiteColor;
    self.tab=add(self.root,YTPivotBarView.class,0,762,390,82);
    UIView *items=add(self.tab,UIView.class,0,0,390,82);
    for(int i=0;i<3;i++){
        UIView *item=add(items,YTPivotBarItemView.class,5+i*128,6,124,54);
        icon(item,YTQTMButton.class,@[@"house.fill",@"safari",@"books.vertical"][i],0,2,124,25);
        title(item,@[@"Trang chủ",@"Khám phá",@"Thư viện"][i],0,28,124,17,11,YES).textAlignment=NSTextAlignmentCenter;
    }
    self.full=add(self.watch,YTMNowPlayingView.class,0,0,390,844);self.full.hidden=YES;
    self.full.backgroundColor=UIColor.blackColor;
    UIView *header=add(self.full,YTMPlayerHeaderView.class,12,42,366,47);
    icon(header,UIButton.class,@"chevron.down",10,5,36,36);
    title(header,@"Đang phát",95,6,176,34,15,YES).textAlignment=NSTextAlignmentCenter;
    icon(header,UIButton.class,@"ellipsis",320,5,36,36);
    self.art=add(add(self.full,YTMPlayerCarouselCell.class,60,106,270,270),YTImageView.class,0,0,270,270);
    picture(self.art,2,0,0,270);
    YTMNowPlayingView *player=(YTMNowPlayingView *)self.full;
    player.mediaTime=24.8;player.totalTime=180;
    player.titleLabel=title(self.full,@"Mây tháng tư",26,389,330,35,26,YES);
    player.bylineLabel=title(self.full,@"Lam Vũ",26,425,200,20,15,NO);
    UIView *scrub=add(self.full,YTMStoryboardScrubber.class,26,460,338,4);scrub.backgroundColor=ZMColor(0x6c6881);add(scrub,UIView.class,0,0,125,4).backgroundColor=UIColor.whiteColor;
    self.controls=add(self.full,YTMPlayerControlsView.class,9,482,372,84);
    self.button=add(self.controls,YTMPlayButton.class,154,10,64,64);
    UIImageView *im=(UIImageView *)add(self.button,UIImageView.class,19,19,26,26);im.image=[UIImage systemImageNamed:@"pause.fill"];im.tintColor=nil;
    for(int i=0;i<4;i++)icon(self.controls,UIButton.class,@[@"shuffle",@"backward.fill",@"forward.fill",@"repeat"][i],(CGFloat[]){22,84,244,306}[i],20,44,44);
    self.action=add(self.full,YTMActionRowView.class,20,577,350,54);
    for(int i=0;i<4;i++)icon(self.action,UIButton.class,@[@"heart",@"plus",@"square.and.arrow.up",@"airplayaudio"][i],26+86*i,7,40,40);
    UIView *q=add(self.full,YTMQueueHeaderReusableView.class,12,649,366,46);
    title(q,@"Phát tiếp theo",17,6,240,34,17,YES);
    self.queue=add(self.full,YTMPlaylistPanelVideoCell.class,12,703,366,78);
    UIView *content=((UICollectionViewCell *)self.queue).contentView;
    UIView *thumb=add(content,YTImageView.class,15,15,48,48);picture(thumb,1,0,0,48);
    title(content,@"Chạm vào biển",76,14,234,26,16,YES);title(content,@"Mộc An",76,41,182,20,13,NO);
    icon(content,UIButton.class,@"line.3.horizontal",304,20,40,40);
    [self.window makeKeyAndVisible];
}
- (void)sceneDidBecomeActive:(UIScene *)scene{
    if(self.started)return;self.started=YES;
    waitFor(1.6,^{
        ZMRefresh();
        [self check:CGRectContainsRect(self.window.bounds,[self.root convertRect:self.root.bounds toView:self.window]) label:@"Entire 390 x 844 test surface inside device window"];
        [self check:Prefs.mode==ZMBoth&&count(self.nav,@"ZM17.surface")==1&&count(self.mini,@"ZM17.surface")==1&&count(self.tab,@"ZM17.surface")==1 label:@"Design reaches navigation, mini and tabs"];
        [self check:count(self.progress,@"ZM17.edge")==1 label:@"UIControl 1pt scrubber"];
        [self check:count(self.play,@"ZM17.surface")==1 label:@"MDCFloatingButton surface"];
        [self check:self.thumb.layer.cornerRadius>0 label:@"YTImageView art"];
        for(UIView *v in @[self.progress,self.play,self.thumb]){
            [self.log appendFormat:@"%@ %@ surface %ld edge %ld round %.1f\n",NSStringFromClass(v.class),NSStringFromCGRect([v convertRect:v.bounds toView:self.window]),(long)count(v,@"ZM17.surface"),(long)count(v,@"ZM17.edge"),v.layer.cornerRadius];
            if(!count(v,@"ZM17.edge"))for(UIView *q=v;q;q=q.superview)[self.log appendFormat:@" > %@ %@ %d %.2f\n",NSStringFromClass(q.class),NSStringFromCGRect(q.frame),q.hidden,q.alpha];
        }
        [self check:!count(self.blocked,@"ZM17.surface") label:@"Excluded subtree unchanged"];
        UIView *surface=self.mini.subviews.firstObject;
        BOOL material=NO;
        for(UIView *v in surface.subviews)if([v isKindOfClass:UIVisualEffectView.class]&&((UIVisualEffectView *)v).effect)material=YES;
        [self check:Studio||material||!Prefs.animate||UIAccessibilityIsReduceTransparencyEnabled() label:@"System glass or accessibility fallback"];
        [self snap:@"Home"];
        [self check:count(self.album,@"ZM17.surface")==1&&count(self.song,@"ZM17.surface")==1 label:@"Album and song surfaces"];
        [self check:count(self.window,@"ZM17.knob")==0 label:@"Floating menu only on Studio"];
        self.search.hidden=NO;ZMRefresh();[self check:count(self.search,@"ZM17.surface")==1 label:@"Search surface"];
        self.search.hidden=YES;ZMRefresh();
        UIImageView *brand=(UIImageView *)add(self.nav,UIImageView.class,16,15,77,26);
        UIImage *original=[UIImage systemImageNamed:@"music.note"];
        brand.image=original;ZMRefresh();
        [self check:CGSizeEqualToSize(brand.image.size,original.size)&&(Studio?(brand.image!=original):(brand.image==original)) label:@"Brand does not change intrinsic image size"];
        brand.hidden=YES;ZMRefresh();[self check:brand.image==original label:@"Original logo restored"];
        [brand removeFromSuperview];
        UISegmentedControl *seg=[[UISegmentedControl alloc]initWithItems:@[@"Nhạc",@"Album"]];seg.frame=CGRectMake(7,115,310,39);
        [self.feed addSubview:seg];ZMRefresh();[self check:count(seg,@"ZM17.surface")==1 label:@"Native library filter"];
        [seg removeFromSuperview];ZMRefresh();
        for(int i=0;i<20;i++){[self.mini setNeedsLayout];[self.mini layoutIfNeeded];ZMRefresh();}
        [self check:count(self.mini,@"ZM17.surface")==1&&count(self.mini,@"ZM17.edge")==1&&surface==self.mini.subviews.firstObject label:@"20 repeated layouts reuse one decoration"];
        [self.play sendActionsForControlEvents:UIControlEventTouchUpInside];
        UIView *hit=[self.play hitTest:CGPointMake(20,20) withEvent:nil];
        [self check:self.taps==1&&hit==self.play label:@"Button hit test and exactly one native action"];
        [self check:[self.feed.superview isEqual:self.root]&&CGRectEqualToRect(self.mini.frame,CGRectMake(0,0,374,64)) label:@"No extra header or displaced mini player"];
        int presses=0;
        for(UIGestureRecognizer *g in self.window.gestureRecognizers){
            if([g isKindOfClass:UILongPressGestureRecognizer.class]&&((UILongPressGestureRecognizer *)g).numberOfTouchesRequired==2){
                presses++;g.state=UIGestureRecognizerStateBegan;waitFor(.18,^{g.state=UIGestureRecognizerStateEnded;});
            }
        }
        [self check:presses==1 label:@"Single two-finger menu recognizer"];
        waitFor(1,^{[self menuTest];});
    });
}
- (void)menuTest{
    UIViewController *nav=self.window.rootViewController.presentedViewController;
    if(![nav isKindOfClass:UINavigationController.class]){[self check:NO label:@"Menu presentation"];[self finish];return;}
    UIViewController *menu=[(UINavigationController *)nav topViewController];
    [self check:findTag(menu.view,1)!=nil&&findTag(menu.view,33)!=nil label:@"Settings and tint"];
    [self snap:@"Menu"];
    void (^flip)(NSInteger,BOOL)=^(NSInteger tag,BOOL enabled){
        UIButton *tile=(UIButton *)findTag(menu.view,tag);
        if(![tile isKindOfClass:UIButton.class]){[self check:NO label:@"Missing toggle"];return;}
        if(tile.selected!=enabled)[tile sendActionsForControlEvents:UIControlEventTouchUpInside];
    };
    UIViewController *(^page)(NSInteger)=^UIViewController *(NSInteger tag){
        UIViewController *p=ZMMenuPage(tag);[p loadViewIfNeeded];return p;
    };
    [self check:findTag(menu.view,18)!=nil&&! [NSUserDefaults.standardUserDefaults boolForKey:@"ZM18.textLookup"] label:@"Lyrics entry and private default"];
    flip(10,NO);
    UIViewController *glassPage=page(32);
    UISegmentedControl *type=(UISegmentedControl *)findTag(glassPage.view,7);
    type.selectedSegmentIndex=1;[type sendActionsForControlEvents:UIControlEventValueChanged];
    [self check:type&&Prefs.clearGlass label:@"Clear glass switched"];
    Prefs.intensity=.44;[Prefs save];
    flip(10,YES);
    UIViewController *themes=page(30);
    [self check:Prefs.mode==ZMBoth&&Prefs.clearGlass&&Prefs.theme==12&&findTag(themes.view,112) label:@"Studio and Glass controls coexist"];
    [self check:count(self.mini.subviews.firstObject,@"ZM17.material")==1||!Prefs.animate||UIAccessibilityIsReduceTransparencyEnabled() label:@"Combined material present"];
    [self check:count(self.feed.subviews.firstObject,@"ZM17.pattern")==1 label:@"Combined Studio pattern present"];
    [menu.view layoutIfNeeded];
    UIScrollView *scroll=(UIScrollView *)menu.view.subviews.firstObject;
    CGPoint top=scroll.contentOffset;
    scroll.contentOffset=CGPointMake(0,MAX(0,scroll.contentSize.height-scroll.bounds.size.height));
    [self snap:@"MixedMenu"];scroll.contentOffset=top;
    UIButton *chip=(UIButton *)findTag(self.feed,700);
    [self check:[[chip titleColorForState:UIControlStateNormal] isEqual:ZMInk(Chip)] label:@"Chip contrast after adding Studio to Glass"];
    Prefs.intensity=.82;[Prefs save];
    flip(1,NO);
    [self check:Prefs.mode==ZMStudio&&count(self.mini.subviews.firstObject,@"ZM17.material")==0 label:@"Studio alone"];
    [self check:ZMThemeCount==24&&Prefs.theme==12 label:@"24 Studio palettes plus native Glass"];
    for(int i=0;i<ZMThemeCount;i++){
        UIButton *t=(UIButton *)findTag(themes.view,100+i);
        [t sendActionsForControlEvents:UIControlEventTouchUpInside];
        [self check:t!=nil&&Prefs.theme==i&&count(self.mini,@"ZM17.surface")==1 label:ZMChoices()[i][0]];
    }
    [(UIButton *)findTag(themes.view,112) sendActionsForControlEvents:UIControlEventTouchUpInside];
    Prefs.intensity=.25;[Prefs save];
    flip(10,NO);
    [self check:Prefs.mode==ZMOriginal&&count(self.mini,@"ZM17.surface")==0 label:@"Both switches off restores original"];
    flip(1,YES);
    [self check:Prefs.mode==ZMGlass&&fabs(Prefs.intensity-.44)<.001&&Prefs.clearGlass label:@"Glass settings restored"];
    flip(10,YES);
    [self check:Prefs.mode==ZMBoth&&fabs(Prefs.intensity-.82)<.001&&Prefs.theme==12 label:@"Combined profile restored"];
    ZMPreferences *reloaded=[ZMPreferences new];[reloaded restore];
    [self check:reloaded.mode==ZMBoth&&reloaded.theme==12&&reloaded.clearGlass&&fabs(reloaded.intensity-.82)<.001 label:@"Reload from persisted values"];
    flip(1,NO);
    [self check:Prefs.mode==ZMStudio&&fabs(Prefs.intensity-.25)<.001 label:@"Studio settings restored"];
    flip(4,YES);
    [nav dismissViewControllerAnimated:NO completion:nil];[Prefs save];
    waitFor(.8,^{
        ZMRefresh();[self snap:@"Studio"];
        [self check:count(self.window,@"ZM17.knob")==1 label:@"Floating button on Studio"];
        [Prefs switchTo:ZMBoth];ZMRefresh();
        [self snap:@"Combined"];
        [self check:[[chip titleColorForState:UIControlStateNormal] isEqual:ZMInk(Chip)] label:@"Chip contrast after adding Glass to Studio"];
        Prefs.theme=0;[Prefs save];ZMRefresh();
        [self snap:@"Variant"];
        for(int i=0;i<8;i++){
            [Prefs switchTo:(ZMSkin)(i%4)];ZMRefresh();
            [self check:count(self.mini,@"ZM17.surface")==((i%4)?1:0)&&count(self.song,@"ZM17.edge")==((i%4)?1:0) label:@"No duplicate layers during toggles"];
        }
        [self.play sendActionsForControlEvents:UIControlEventTouchUpInside];
        [self check:self.taps==2&&[self.play hitTest:CGPointMake(20,20) withEvent:nil]==self.play label:@"Native tap remains single after switching"];
        Prefs.effects=NO;[Prefs save];ZMRefresh();
        [self check:!Prefs.animate&&count(self.mini.subviews.firstObject,@"ZM17.material")==0 label:@"Reduce effects and remove glass effect layers"];
        [Prefs reset];[Prefs save];
        self.full.hidden=NO;self.feed.hidden=YES;self.mini.hidden=YES;self.tab.hidden=YES;ZMRefresh();
        [self check:count(self.controls,@"ZM17.surface")==1&&count(self.button,@"ZM17.surface")==1&&count(self.full,@"ZM17.surface")==1 label:@"Full player and transport"];
        [self check:count(self.action,@"ZM17.surface")==1&&count(self.queue,@"ZM17.surface")==1 label:@"Action and queue"];
        [self check:count(self.art,@"ZM17.edge")==1&&count(self.window,@"ZM17.knob")==0 label:@"Art and no floating obstruction"];
        waitFor(.6,^{
            [self snap:@"Player"];
            NSString *lrc=@"[00:03.1]Từng đám mây ngang qua\n[00:10.2]Để lại màu xanh biếc\n[00:21.03]Tháng tư vừa ghé cửa\n[00:28.5]Thả nắng lên vai em\n[00:30.7]Ngoài kia mưa đã tan";
            NSArray *test=ZMLines(@"[offset:200]\n[00:10.00][00:20.5]two\n[00:03.001]one\n[00:88]invalid");
            [self check:test.count==3&&ZMActive(test,1)==-1&&ZMActive(test,20.31)==2&&ZMActive(test,3)==0&&ZMActive(test,9.81)==1&&ZMLines(@"broken").count==0 label:@"LRC ordering, offset, duplicates, invalid input and backward seek"];
            NSArray *rows=@[@{@"trackName":@"Cloud",@"artistName":@"Rain",@"duration":@180,@"syncedLyrics":lrc}];
            [self check:ZMPickLyrics(rows,@"cloud",@"RAIN",181)!=nil&&!ZMPickLyrics(rows,@"Cloud",@"Rain",200)&&!ZMPickLyrics(rows,@"Cloud",@"Snow",180) label:@"Synthetic provider match and wrong version rejection"];
            [NSUserDefaults.standardUserDefaults setObject:@{@"mây tháng tư␟lam vũ":lrc} forKey:@"ZM18.imports"];
            NSArray *stored=ZMStoreLyrics(ZMStoreLyrics(nil,@"studio",180),@"live",260);
            [self check:[ZMSavedLyrics(stored,181) isEqual:@"studio"]&&[ZMSavedLyrics(stored,259) isEqual:@"live"]&&!ZMSavedLyrics(stored,400)&&[ZMSavedLyrics(@"old",200) isEqual:@"old"] label:@"Saved lyrics separated by recording length"];
            NSArray *h=ZMHistoryAdd(@[],@"A",@"B",5,NO,1);h=ZMHistoryAdd(h,@"C",@"",5,NO,2);h=ZMHistoryAdd(h,@"A",@"B",30,YES,3);
            [self check:h.count==2&&[h[0][@"song"] isEqual:@"A"]&&[h[0][@"plays"] intValue]==1&&[h[0][@"seconds"] intValue]==35 label:@"History merges repeats and counts plays"];
            [self check:ZMToggleFavorite(@"A",@"B")&&ZMIsFavorite(@"A",@"B")&&!ZMToggleFavorite(@"A",@"B")&&!ZMIsFavorite(@"A",@"B") label:@"Favorite toggles"];
            NSData *backup=ZMBackup();
            [self check:backup.length>0&&ZMRestore(backup)&&!ZMRestore([@"{}" dataUsingEncoding:NSUTF8StringEncoding])&&![NSUserDefaults.standardUserDefaults boolForKey:@"ZM18.textLookup"] label:@"Backup round trip rejects other files"];
            [self check:ZMRomanize(@"Привет").length>0&&!ZMRomanize(@"Mây tháng tư") label:@"Romanize only other scripts"];
            ZMSleep(15);BOOL running=[ZMSleepStatus() hasPrefix:@"Còn"];ZMSleep(0);
            [self check:running&&[ZMSleepStatus() isEqual:@"Đang tắt"] label:@"Sleep timer starts and cancels"];
            BOOL pages=YES;for(NSNumber *n in @[@40,@41,@42,@43,@45]){UIViewController *p=ZMMenuPage(n.integerValue);[p loadViewIfNeeded];pages=pages&&p!=nil;}
            [self check:pages label:@"Feature pages load"];
            ZMRefresh();
            UIButton *open=(UIButton *)findTag(self.full,18181);
            [open sendActionsForControlEvents:UIControlEventTouchUpInside];ZMRefresh();ZMRefresh();
            [self check:open&&count(self.full,@"ZM18.lyrics")==1&&count(self.full,@"ZM18.open")==1 label:@"Single lyrics panel in player"];
            [Prefs save];ZMRefresh();
            [self check:count(self.full,@"ZM18.lyrics")==1&&count(self.full,@"ZM18.open")==1 label:@"Lyrics stay open when the style changes"];
            waitFor(.9,^{
            ZM18Words *words=nil;for(UIView *v in self.full.subviews)if([v isKindOfClass:ZM18Words.class])words=(ZM18Words *)v;
            [self check:words.lines.count==5&&words.current==2 label:@"Follow native playback clock"];
            [self snap:@"Lyrics"];
            YTMNowPlayingView *player=(YTMNowPlayingView *)self.full;player.mediaTime=4;[words tick];[words tick];
            [self check:words.current==0 label:@"Backward seek and pause"];
            player.mediaTime=35;[words tick];[self check:words.current==4 label:@"Seek forward"];
            player.titleLabel.text=@"Khác";[words tick];[self check:!words.lines.count&&words.current==-1 label:@"Clear lyrics when host changes song"];
            player.titleLabel.text=@"Mây tháng tư";
            UIView *carousel=self.art.superview;
            [self.watch insertSubview:carousel belowSubview:self.full];
            self.full.backgroundColor=UIColor.clearColor;ZMRefresh();
            [self check:count(self.full,@"ZM17.surface")==0&&self.full.backgroundColor!=nil&&CGColorGetAlpha(self.full.backgroundColor.CGColor)==0&&count(self.button,@"ZM17.surface")==1 label:@"Transparent controls do not cover sibling artwork"];
            self.full.frame=CGRectMake(0,380,390,464);ZMRefresh();
            [self check:count(self.watch,@"ZM18.open")==1&&count(self.full,@"ZM18.open")==0&&count(self.full,@"ZM18.lyrics")==0 label:@"Anchor on watch view when art and controls are siblings"];
            self.art.hidden=YES;ZMRefresh();
            [self check:count(self.watch,@"ZM18.open")==1 label:@"Carousel anchor without visible thumbnail"];
            self.art.hidden=NO;self.full.frame=CGRectMake(0,0,390,844);
            [self.full addSubview:carousel];ZMRefresh();
            [self check:count(self.watch,@"ZM18.open")==0&&count(self.full,@"ZM18.open")==1 label:@"Clean up old lyrics anchor on layout change"];
            [self check:count(self.full,@"ZM17.surface")==1 label:@"Full background returns with inline artwork"];
            self.full.hidden=YES;self.feed.hidden=NO;self.mini.hidden=NO;self.tab.hidden=NO;ZMRefresh();
            Prefs.custom=ZMColor(0xffbb55);Prefs.intensity=.64;[Prefs save];ZMRefresh();
            NSDictionary *d=[NSUserDefaults.standardUserDefaults dictionaryForKey:[Domain stringByAppendingString:@".profile.3"]];
            [self check:[d[@"rgb"] intValue]==0xffbb55&&fabs([d[@"intensity"] doubleValue]-.64)<.001 label:@"Accent and opacity saved"];
            self.mini.backgroundColor=UIColor.systemPurpleColor;ZMRefresh();
            Prefs.mode=ZMOriginal;[Prefs save];ZMRefresh();
            [self check:[self.mini.backgroundColor isEqual:UIColor.systemPurpleColor] label:@"Restore latest host background"];
            self.mini.backgroundColor=nil;
            [self check:count(self.full,@"ZM18.open")==0&&count(self.watch,@"ZM18.open")==0 label:@"Lyrics overlay teardown"];
            [self check:count(self.feed,@"ZM17.surface")==0&&count(self.tab,@"ZM17.edge")==0&&self.wall.alpha==1&&self.thumb.layer.cornerRadius==0&&self.thumb.clipsToBounds==NO&&count(self.mini,@"ZM17.surface")==0&&count(self.song,@"ZM17.surface")==0 label:@"Restore all surfaces"];
            waitFor(.4,^{[self snap:@"Default"];[self finish];});
            });
        });
    });
}
- (void)finish{
    NSString *result=[(self.failed?@"FAIL\n":@"PASS\n") stringByAppendingString:self.log];
    [result writeToFile:docs(@"Result.txt") atomically:YES encoding:NSUTF8StringEncoding error:nil];
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(HostApp.class));}}
