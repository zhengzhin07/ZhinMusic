#import "ZM.h"
#import <objc/runtime.h>
#import <math.h>


@interface ZM17Style:NSObject
@property(nonatomic) ZMRole role;
@property(nonatomic) NSInteger revision;
@property(nonatomic) CGRect bounds;
@property(nonatomic,strong) NSMutableDictionary *before,*written;
@property(nonatomic,strong) ZM17Surface *surface;
@property(nonatomic,strong) CALayer *edge;
@property(nonatomic,strong) UIColor *chipBefore,*chipWritten;
@end
@implementation ZM17Style
- (instancetype)init{if((self=[super init])){_before=[NSMutableDictionary dictionary];_written=[NSMutableDictionary dictionary];}return self;}
@end

static NSMapTable<UIView *,ZM17Style *> *states;
static __weak UIWindow *window;
static BOOL scheduled,walking;
static NSInteger budget;

static NSTimer *fallback;
static NSString *report;
static NSString *cls(id v){return NSStringFromClass([v class])?:@"";}
static BOOL banned(NSString *name){
    static NSArray *blocks;static dispatch_once_t once;
    dispatch_once(&once,^{
        blocks=@[@"Login",@"SignIn",@"Auth",@"Account",@"Privacy",@"Payment",@"Password",@"Billing",@"Purchase",@"StoreKit",
        @"Checkout",@"WebView",@"Consent",@"YTAd",@"YTMAd",@"Advert",@"Sponsored",@"Premium",@"Passcode",@"Keyboard",
        @"Permission",@"Avatar",@"Settings",@"AlertController",@"PersonalInfo",@"ErrorView",@"YTMFeedStatus",@"Promo",@"AdBreak"];
    });
    for(NSString *w in blocks)if([name rangeOfString:w options:NSCaseInsensitiveSearch].location!=NSNotFound)return YES;
    return NO;
}
static UIWindow *front(void){
    UIWindow *normal=nil;
    for(UIScene *sc in UIApplication.sharedApplication.connectedScenes){
        if(sc.activationState!=UISceneActivationStateForegroundActive||![sc isKindOfClass:UIWindowScene.class])continue;
        for(UIWindow *w in ((UIWindowScene *)sc).windows){
            if(w.hidden||w.alpha<.02||w.windowLevel!=UIWindowLevelNormal||!w.rootViewController.viewIfLoaded.window)continue;
            if(w.isKeyWindow)return w;
            if([cls(w) isEqual:@"YTMainWindow"])normal=w;
        }
    }
    return normal;
}
static BOOL eligible(UIWindow *w){
    UIViewController *c=w.rootViewController;
    for(int i=0;c&&i<32;i++){
        if(banned(cls(c)))return NO;
        if(c.presentedViewController&&!ZMHasPanel())c=c.presentedViewController;
        else if([c isKindOfClass:UINavigationController.class])c=((UINavigationController *)c).visibleViewController;
        else if([c isKindOfClass:UITabBarController.class])c=((UITabBarController *)c).selectedViewController;
        else break;
    }
    return w&&c!=nil;
}
static BOOL same(id a,id b){return a==b||[a isEqual:b];}
static void put(UIView *v,ZM17Style *s,NSString *key,id val){
    id old=[v valueForKeyPath:key]?:NSNull.null;
    if(!s.written[key]&&same(old,val))return;
    if(!same(old,s.written[key]))s.before[key]=old;
    if(!same(old,val))[v setValue:val==NSNull.null?nil:val forKeyPath:key];
    s.written[key]=[v valueForKeyPath:key]?:NSNull.null;
}
static void undo(UIView *v){
    ZM17Style *s=[states objectForKey:v];if(!s)return;
    if(s.chipWritten&&[v isKindOfClass:UIButton.class]){
        UIButton *b=(UIButton *)v;
        if(same([b titleColorForState:UIControlStateNormal],s.chipWritten))
            [b setTitleColor:s.chipBefore forState:UIControlStateNormal];
    }
    [s.edge removeFromSuperlayer];[s.surface removeFromSuperview];
    for(NSString *key in s.written){
        @try{
            if(same([v valueForKeyPath:key]?:NSNull.null,s.written[key])){
                id old=s.before[key];[v setValue:old==NSNull.null?nil:old forKeyPath:key];
            }
        }@catch(NSException *e){}
    }
    [states removeObjectForKey:v];
}
static void surface(UIView *v,ZM17Style *s){
    ZMRole r=s.role;
    CGRect box=v.bounds;
    if(r==Navigation||r==Transport||r==Action||r==Header)box=CGRectInset(box,5,2);
    if(r==Tab)box=CGRectInset(box,5,5);
    if(r==Tabs)box=CGRectInset(box,3,0);
    if(r==Control||r==Play)box=CGRectInset(box,1,1);
    if(r==Song||r==Queue||r==Album)box=CGRectInset(box,3,3);
    if(box.size.width<1||(box.size.height<1&&r!=Seek))return;
    if(r!=Art&&r!=Disc&&r!=Seek){
        UIView *base=ZMPanel(box,r);
        s.surface=(ZM17Surface *)base;
        if(Studio&&!GlassOn&&Prefs.animate&&(r==Album||r==Queue||r==Song||r==Mini||r==Chip||r==Navigation)){
            CALayer *l=base.layer;l.masksToBounds=NO;
            CGFloat d=MIN(4,[ZMPalette()[16] doubleValue]);
            l.shadowColor=(d?UIColor.blackColor:Prefs.accent).CGColor;l.shadowOffset=CGSizeMake(d,d);
            l.shadowOpacity=[ZMPalette()[14] floatValue];l.shadowRadius=MIN(9,[ZMPalette()[15] doubleValue]);
            l.shadowPath=[UIBezierPath bezierPathWithRoundedRect:base.bounds cornerRadius:l.cornerRadius].CGPath;
            for(CALayer *a in l.sublayers)a.cornerRadius=l.cornerRadius;
        }
        [v insertSubview:base atIndex:0];
    }
    if(r!=Canvas&&r!=Player){s.edge=ZMRim(box,r);[v.layer addSublayer:s.edge];}
}
static void apply(UIView *v,ZMRole role,NSHashTable *seen){
    ZM17Style *s=[states objectForKey:v];
    if(s&&(s.role!=role||s.revision!=Prefs.revision||!CGRectEqualToRect(s.bounds,v.bounds)||
        (s.surface&&s.surface.superview!=v)||(s.edge&&s.edge.superlayer!=v.layer))){
        undo(v);s=nil;
    }
    if(!s){
        s=[ZM17Style new];s.role=role;s.bounds=v.bounds;s.revision=Prefs.revision;
        [states setObject:s forKey:v];
        if(role==Brand){
            UILabel *label=[[UILabel alloc]initWithFrame:v.bounds];label.userInteractionEnabled=NO;
            label.text=@"ZhinMusic";label.textColor=ZMP(7);label.font=[UIFont systemFontOfSize:18 weight:UIFontWeightBlack];
            label.adjustsFontSizeToFitWidth=YES;label.minimumScaleFactor=.65;
            ZM17Surface *host=[[ZM17Surface alloc]initWithFrame:v.bounds];host.userInteractionEnabled=NO;
            [host addSubview:label];[v addSubview:host];s.surface=host;
        }else if(role!=TabIcon&&role!=Clear&&role!=Title&&role!=BarTitle&&role!=ChipText&&role!=OverlayText&&role!=WallpaperSource&&role!=Backdrop)surface(v,s);
    }
    if(role==Clear||role==Backdrop){
        put(v,s,@"backgroundColor",UIColor.clearColor);
    }else if(role==WallpaperSource){
        put(v,s,@"alpha",@(Studio?.18:.55));
    }else if(role==Art||role==Disc){
        put(v,s,@"layer.cornerRadius",@(ZMRound(role,v.bounds.size)));put(v,s,@"clipsToBounds",@YES);
    }else if(role==Brand){
        UIImageView *img=(UIImageView *)v;
        if(img.image&&img.image!=s.written[@"image"]){
            CGSize z=img.image.size;
            if(z.width>0&&z.height>0&&z.width<500&&z.height<180){
                UIImage *empty=[[[UIGraphicsImageRenderer alloc]initWithSize:z] imageWithActions:^(UIGraphicsImageRendererContext *context){}];
                put(v,s,@"image",empty);
            }
        }
    }else if(role==OverlayText){
        put(v,s,@"textColor",UIColor.whiteColor);
        put(v,s,@"layer.shadowColor",(__bridge id)UIColor.blackColor.CGColor);
        put(v,s,@"layer.shadowOpacity",@.86);put(v,s,@"layer.shadowRadius",@2);
        put(v,s,@"layer.shadowOffset",[NSValue valueWithCGSize:CGSizeMake(0,1)]);
    }else if(role==Title||role==BarTitle||role==ChipText){
        if([v isKindOfClass:UILabel.class]){
            UILabel *l=(UILabel *)v;
            UIColor *ink=ZMInk(role==ChipText?Chip:role==BarTitle?Song:Mini);
            if(!Studio&&role==BarTitle)ink=UIColor.whiteColor;
            if(Studio&&role==BarTitle&&Prefs.card!=3&&l.font.pointSize<=13)ink=ZMP(8);
            put(v,s,@"textColor",ink);
        }
    }else{
        if(role==TabIcon||role==Control||role==Play||role==Chip||role==Tab||role==Seek||role==Filter)
            put(v,s,@"tintColor",Studio&&role!=Seek?ZMInk(role):Prefs.accent);
        if(role!=Seek&&role!=TabIcon&&role!=Canvas&&role!=Player)
            put(v,s,@"backgroundColor",UIColor.clearColor);
        if(role==Chip&&Studio&&[v isKindOfClass:UIButton.class]){
            UIButton *b=(UIButton *)v;UIColor *old=[b titleColorForState:UIControlStateNormal];
            if(!same(old,ZMInk(Chip))){
                if(!same(old,s.chipWritten))s.chipBefore=old;
                s.chipWritten=ZMInk(Chip);
                [b setTitleColor:s.chipWritten forState:UIControlStateNormal];
            }
        }
        if(role==Filter&&[v isKindOfClass:UISegmentedControl.class])
            put(v,s,@"selectedSegmentTintColor",[Prefs.accent colorWithAlphaComponent:.46]);
        if(role==Mini||role==Chip||role==Play)put(v,s,@"layer.cornerRadius",@(ZMRound(role,v.bounds.size)));
    }
    [seen addObject:v];
}
static BOOL isClass(UIView *v,NSString *name){
    Class c=NSClassFromString(name);return c&&[v isKindOfClass:c];
}
static BOOL one(NSString *n,NSArray *names){return [names containsObject:n];}
enum {Feed=1,Watch=2,Small=4,Nav=8,Bottom=16,TabItem=32,Full=64,ControlGroup=128,Carousel=256,QueueCell=512,Wallpaper=1024,InCard=2048,InChip=4096,InHeader=8192,InButton=16384,OverlayOnly=32768};
static void clearAncestors(UIView *view,NSHashTable *seen){
    for(UIView *v=view.superview;v;v=v.superview){
        NSString *n=cls(v);
        if([n isEqual:@"YTMBrowseContainerView"]||[n isEqual:@"YTMWatchView"])break;
        if([v isKindOfClass:UIControl.class]||[v isKindOfClass:UICollectionViewCell.class]||banned(n))break;
        if(v.bounds.size.width<window.bounds.size.width*.75||v.bounds.size.height<window.bounds.size.height*.4)continue;
        if(([v isMemberOfClass:UIView.class]||[v isMemberOfClass:UIScrollView.class]||one(n,@[@"YTWrapperView",@"YTMTabView"]))&&![seen containsObject:v])apply(v,Clear,seen);
    }
}
static BOOL safeCell(UIView *root,int depth){
    if(depth>4)return YES;
    for(UIView *child in root.subviews){
        if([child isKindOfClass:ZM17Surface.class])continue;
        if(banned(cls(child))||[child isKindOfClass:UICollectionView.class]||!safeCell(child,depth+1))return NO;
    }
    return YES;
}
// A transparent controls overlay must never hide a sibling video or cover.
// Full-screen gradients are safe only if the artwork is in the same subtree.
static BOOL containsCarousel(UIView *host,int depth,NSInteger *remaining){
    if(depth>8||*remaining<=0)return NO;
    for(UIView *c in host.subviews){
        if(--(*remaining)<0)return NO;
        if(c.hidden||c.alpha<.01||[c isKindOfClass:ZM17Surface.class])continue;
        NSString *name=cls(c);
        if([name isEqual:@"YTMPlayerCarouselCell"]||[name isEqual:@"YTMPlayerCarouselView"])return YES;
        if(!banned(name)&&containsCarousel(c,depth+1,remaining))return YES;
    }
    return NO;
}
static void walk(UIView *v,NSUInteger zone,int depth,NSHashTable *seen){
    if(!v||--budget<0||depth>60||!v.window||v.hidden||v.alpha<.01||[v isKindOfClass:ZM17Surface.class])return;
    NSString *n=cls(v);
    if([n hasPrefix:@"ZM18"]||[n hasPrefix:@"ZM17"]||[v isKindOfClass:UITextField.class]||[v isKindOfClass:UITextView.class]||banned(n))return;
    BOOL visible=CGRectIntersectsRect([v convertRect:v.bounds toView:window],window.bounds);if(!visible&&v.clipsToBounds)return;
    if(visible)ZMLookAt(v);
    if(Prefs.mode==ZMOriginal){
        for(UIView *child in v.subviews){if(budget<=0)break;walk(child,zone,depth+1,seen);}
        return;
    }
    ZMRole r=None;CGFloat w=v.bounds.size.width,h=v.bounds.size.height;
    if([n isEqual:@"YTMBrowseContainerView"]){zone=Feed;if(w>200&&h>180)r=Canvas;}
    else if([n isEqual:@"YTMWatchView"]){zone=Watch;}
    else if([n isEqual:@"YTMGradientBackgroundView"]&&(zone&Watch)){
        if(h>0&&h<140&&w>160)r=Backdrop;
    }else if(isClass(v,@"YTMMiniPlayerView")&&(zone&Watch)){
        zone|=Small;if(w>160&&h>=36&&h<150)r=Mini;
    }else if([n isEqual:@"YTMNavigationBarView"]&&(zone&Feed)){
        zone|=Nav;if(w>165&&h>=32&&h<127)r=Navigation;
    }else if([n isEqual:@"YTPivotBarView"]||[n isEqual:@"YTFloatingPivotBarView"]){
        zone=Bottom;if(w>170&&h>30&&h<180)r=Tabs;
    }else if([n isEqual:@"YTPivotBarItemView"]&&(zone&Bottom)){
        zone|=TabItem;if(w>25&&h>20&&w<220)r=Tab;
    }else if(isClass(v,@"YTMPlaylistPanelVideoCell")&&(zone&Watch)){
        zone|=QueueCell;if(!(zone&Small)&&w>140&&h>=40&&h<210){r=Queue;zone|=InCard;}
    }else if((zone&Feed)&&[n isEqual:@"YTLightweightBrowseBackgroundView"]){
        zone|=Wallpaper;r=WallpaperSource;
    }else if((zone&Feed)&&one(n,@[@"YTLightweightAsyncCollectionView",@"YTAsyncCollectionView"])&&[v isKindOfClass:UIScrollView.class]&&w>200&&h>180){
        r=Clear;clearAncestors(v,seen);
    }else if((zone&Feed)&&one(n,@[@"YTMChipCloudScrollableChipView",@"YTMChipCloudChipView",@"YTMChipCloudFloatingChipView",@"YTMSortFilterButton",@"YTMTogglePillView"])&&w>24&&h>20&&h<85){
        zone|=InChip;r=Chip;
    }else if((zone&Feed)&&one(n,@[@"YTMSearchBarViewV2",@"YTMSearchBarView",@"YTMPlaylistSearchQueryView",@"YTMSearchQueryView"])&&w>125&&h>=28&&h<100){
        r=SearchBox;zone|=InHeader;
    }else if((zone&Feed)&&[v isMemberOfClass:UISegmentedControl.class]&&w>94&&h>=25&&h<68){
        r=Filter;
    }else if((zone&Feed)&&!(zone&InCard)&&w>=95&&h>=42&&h<=365&&visible&&
        one(n,@[@"_ASCollectionViewCell",@"YTMMusicResponsiveListItemCell",@"YTMLightweightMusicTwoColumnItemCell",@"YTMLightweightMusicTwoRowItemCell",@"YTMLightweightMusicCardShelfCell",@"YTMLightweightMusicSpotlightItemCell",@"YTMLightweightSingleItemShelfCell",@"YTMSearchSuggestionCell",@"YTMLightweightSearchSuggestionCell",@"YTMVideoMetadataCell",@"YTMLightweightVideoMetadataCell"])&&safeCell(v,0)){
        zone|=InCard;r=h<120?Song:Album;
    }else if((zone&(Watch|Feed))&&w>105&&h>=28&&h<164&&one(n,@[@"YTMPlayerHeaderView",@"YTMPlayerTabView",@"YTMQueueHeaderReusableView",@"YTMQueueFooterReusableView",@"YTMPlaylistPanelFooterView",@"YTMPlaybackQueueAutoplayHeaderReusableView",@"YTMMusicDetailHeaderButtonsBylineView",@"YTMMusicPlaylistShelfHeaderView",@"YTMTabHeaderView",@"YTMMusicSectionHeaderView",@"YTMSearchSuggestSectionHeaderView"])){
        r=Header;zone|=InHeader;
    }else if((zone&Watch)&&!(zone&Small)&&[n isEqual:@"YTMNowPlayingView"]&&w>180&&h>105){
        zone|=Full;NSInteger remaining=100;
        if(containsCarousel(v,0,&remaining))r=Player;
        else zone|=OverlayOnly;
    }else if((zone&Watch)&&one(n,@[@"YTMPlayerControlsView",@"YTMActionRowView"])){
        zone|=ControlGroup;if(w>120&&h>25&&h<320)r=[n isEqual:@"YTMActionRowView"]?Action:Transport;
    }else if((zone&Watch)&&one(n,@[@"YTMPlayerCarouselCell",@"YTMPlayerCarouselView"]))zone|=Carousel;
    else if((zone&(Small|QueueCell|Carousel|Full|Watch|InCard))&&one(n,@[@"YTImageView",@"YTMMusicThumbnailView",@"YTVideoThumbnailView"])&&w>28&&h>28&&fabs(w-h)<6&&
            ((zone&(Small|Carousel|Full|InCard))||[cls(v.superview) isEqual:@"YTMVideoOverlayView"]))r=Studio&&Prefs.vinyl&&!(zone&InCard)?Disc:Art;
    else if((zone&Watch)&&one(n,@[@"YTMStoryboardScrubber",@"YTPlayerBarView",@"YTPlayerBarSegmentedProgressView"])&&w>=70)r=Seek;
    else if((zone&TabItem)&&[n isEqual:@"YTQTMButton"]&&[v isKindOfClass:UIButton.class])r=TabIcon;
    else if((zone&(Small|Nav|ControlGroup|InHeader|InCard|Full|Feed))&&!(zone&(InChip|InButton))&&[v isKindOfClass:UIControl.class]&&w>19&&w<110&&h>19&&h<105&&
           (one(n,@[@"MDCFloatingButton",@"QTMButton",@"YTMNavbarActivityButton",@"YTMPlayButton",@"YTMPlaybackButton",@"YTMMDCLoopButton",@"YTMShuffleButton",@"YTPlaybackButton",@"YTMRoundButton",@"YTMRectangularButton",@"YTMNavigationButton"])||
             ((zone&(Small|ControlGroup|InCard|InHeader))&&[n isEqual:@"UIButton"]))){
        r=(zone&ControlGroup)?Play:Control;zone|=InButton;
    }else if(Studio&&(zone&Nav)&&[cls(v.superview) isEqual:@"YTMNavigationBarView"]&&[v isMemberOfClass:UIImageView.class]&&w>65&&w<115&&h>17&&h<35&&w/h>2.2)r=Brand;
    else if((zone&(InCard|InChip|Full|Small|TabItem|Nav|ControlGroup|InHeader|Feed))&&[v isKindOfClass:UILabel.class]&&!(zone&InButton)){
        if(Studio&&(zone&InChip))r=ChipText;
        else if((zone&OverlayOnly)&&!(zone&(InCard|ControlGroup|InHeader))&&one(n,@[@"YTFormattedStringLabel",@"YTMScrollingLabel",@"UILabel"]))r=OverlayText;
        else if((zone&(InCard|Full|Small|TabItem|Nav|ControlGroup|InHeader))&&(one(n,@[@"YTFormattedStringLabel",@"YTMScrollingLabel",@"UIButtonLabel",@"UILabel"])))r=(zone&InCard)?BarTitle:Title;
        else if(Studio&&(zone&Feed)&&[n isEqual:@"YTFormattedStringLabel"]&&v.bounds.size.height>=21)r=Title;
    }else if((zone&InCard)&&[v.superview isKindOfClass:UICollectionViewCell.class]&&v==((UICollectionViewCell *)v.superview).contentView)r=Clear;
    if(visible&&r!=None&&w>.5&&(h>.5||(r==Seek&&h>0)))@try{
        apply(v,r,seen);
    }@catch(NSException *e){undo(v);}
    if(zone&Wallpaper||r==Brand||r==Art||r==Disc)return;
    for(UIView *child in v.subviews){if(budget<=0)break;walk(child,zone,depth+1,seen);}
}
@interface ZM17Gesture:NSObject<UIGestureRecognizerDelegate>
@property(nonatomic,strong) UILongPressGestureRecognizer *hold;
@property(nonatomic) BOOL notified;
@end
@implementation ZM17Gesture
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)touch{
    if(ZMHasPanel()||!eligible(window))return NO;
    for(UIView *v=touch.view;v;v=v.superview)if(banned(cls(v)))return NO;
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other{return YES;}
- (void)open:(UILongPressGestureRecognizer *)g{
    if(g.state==UIGestureRecognizerStateBegan&&eligible(window))ZMShow(window);
}
- (void)bind:(UIWindow *)w{
    if(_hold.view==w&&_hold)return;
    [_hold.view removeGestureRecognizer:_hold];
    _hold=[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(open:)];
    _hold.numberOfTouchesRequired=2;_hold.minimumPressDuration=.8;_hold.delegate=self;
    _hold.cancelsTouchesInView=NO;_hold.delaysTouchesBegan=NO;_hold.delaysTouchesEnded=NO;
    [w addGestureRecognizer:_hold];
}
@end
static ZM17Gesture *handler;
NSString *ZMReport(void){return report?:@"Chưa nhận thanh gốc. Đóng menu rồi mở Trang chủ.";}
void ZMRefresh(void){
    if(walking||!NSThread.isMainThread||!states)return;
    UIWindow *w=front();if(!w)return;
    walking=YES;window=w;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    @try{
        [handler bind:w];
        ZMPrepareLyrics();
        NSHashTable *seen=[NSHashTable weakObjectsHashTable];budget=4400;
        if((Prefs.mode!=ZMOriginal||ZMHasPanel())&&eligible(w)){
            UIViewController *host=w.rootViewController;
            if(!ZMHasPanel())while(host.presentedViewController)host=host.presentedViewController;
            walk(host.viewIfLoaded,0,0,seen);
        }
        ZMFinishLyrics();
        BOOL nav=NO,mini=NO,tabs=NO;NSUInteger controls=0,cards=0;BOOL playing=NO;
        for(UIView *v in states.keyEnumerator.allObjects){
            if(![seen containsObject:v]){undo(v);continue;}
            switch([states objectForKey:v].role){
                case Mini:mini=YES;break;case Navigation:nav=YES;break;case Tabs:tabs=YES;break;
                case Control:case Play:controls++;break;case Song:case Album:case Queue:cards++;break;case Player:case Transport:playing=YES;break;default:break;
            }
        }
        report=[NSString stringWithFormat:@"Thanh trên %@   Tab %@   Mini %@   Phát %@\n%lu thẻ đang hiện  •  %lu nút điều khiển",nav?@"✓":@"–",tabs?@"✓":@"–",mini?@"✓":@"–",playing?@"✓":@"–",(unsigned long)cards,(unsigned long)controls];
        ZMFloating(w,Studio&&Prefs.floating&&Prefs.mode!=ZMOriginal&&tabs&&!playing&&!ZMHasPanel()&&eligible(w)&&!w.rootViewController.presentedViewController);
        if(!handler.notified&&seen.count&&!ZMHasPanel()&&![NSUserDefaults.standardUserDefaults boolForKey:[Domain stringByAppendingString:@".seen"]]){
            handler.notified=YES;[NSUserDefaults.standardUserDefaults setBool:YES forKey:[Domain stringByAppendingString:@".seen"]];
            UILabel *note=[[UILabel alloc] initWithFrame:CGRectMake(15,w.safeAreaInsets.top+70,w.bounds.size.width-30,44)];
            note.text=@"Giữ 2 ngón để mở giao diện và lời bài hát";note.font=[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];note.textAlignment=NSTextAlignmentCenter;note.adjustsFontSizeToFitWidth=YES;
            note.layer.cornerRadius=21;note.clipsToBounds=YES;note.userInteractionEnabled=NO;note.textColor=UIColor.whiteColor;note.backgroundColor=ZMColor(0x101119);[w addSubview:note];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{[note removeFromSuperview];});
        }
    }@catch(NSException *e){
        ZMFloating(w,NO);for(UIView *v in states.keyEnumerator.allObjects)undo(v);
        report=@"Đã trả giao diện gốc sau thay đổi bố cục.";
    }@finally{[CATransaction commit];walking=NO;}
}
void ZMRequest(void){
    if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{ZMRequest();});return;}
    if(scheduled||walking)return;
    scheduled=YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,95*NSEC_PER_MSEC),dispatch_get_main_queue(),^{scheduled=NO;ZMRefresh();});
}
static void bindLayouts(void){
    static NSMutableSet *bound;if(!bound)bound=[NSMutableSet set];
    for(NSString *name in @[@"YTMMiniPlayerView",@"YTPivotBarView",@"YTMNavigationBarView",@"YTMWatchView",@"YTPivotBarItemView"]){
        if([bound containsObject:name])continue;
        Class c=NSClassFromString(name);SEL sel=@selector(layoutSubviews);
        if(!c||![c isSubclassOfClass:UIView.class]||![c instancesRespondToSelector:sel])continue;
        Method m=class_getInstanceMethod(c,sel);Method parent=class_getInstanceMethod(class_getSuperclass(c),sel);
        if(!m||m==parent||method_getNumberOfArguments(m)!=2)continue;
        char type[8]={0};method_getReturnType(m,type,sizeof(type));if(type[0]!='v')continue;
        IMP old=method_getImplementation(m);if(!old)continue;
        IMP replacement=imp_implementationWithBlock(^(UIView *v){
            ((void(*)(id,SEL))old)(v,sel);
            if(v.window&&Prefs.mode!=ZMOriginal&&!walking)ZMRequest();
        });
        if(replacement){method_setImplementation(m,replacement);[bound addObject:name];}
    }
}
static void resume(void){
    bindLayouts();
    if(!fallback){
        fallback=[NSTimer scheduledTimerWithTimeInterval:1.35 repeats:YES block:^(NSTimer *timer){
            if(Prefs.mode!=ZMOriginal||!handler.hold.view||window!=front())ZMRefresh();
        }];fallback.tolerance=.25;
    }
    ZMRequest();
}
void ZMStart(void){
    NSBundle *b=NSBundle.mainBundle;NSString *exe=[b objectForInfoDictionaryKey:@"CFBundleExecutable"];
    if([b.bundlePath.pathExtension isEqual:@"appex"]||(![exe isEqual:@"ZhinMusic"]&&![exe isEqual:@"YouTubeMusic"]&&![b.bundleIdentifier isEqual:@"com.google.ios.youtubemusic"]))return;
    if(states)return;states=[NSMapTable weakToStrongObjectsMapTable];handler=[ZM17Gesture new];

    NSNotificationCenter *nc=NSNotificationCenter.defaultCenter;
    for(NSString *key in @[UIApplicationDidBecomeActiveNotification,UIWindowDidBecomeKeyNotification,UIDeviceOrientationDidChangeNotification]){
        [nc addObserverForName:key object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){resume();}];
    }
    for(NSString *key in @[UIAccessibilityReduceMotionStatusDidChangeNotification,UIAccessibilityReduceTransparencyStatusDidChangeNotification,NSProcessInfoPowerStateDidChangeNotification]){
        [nc addObserverForName:key object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){Prefs.revision++;ZMRequest();}];
    }
    [nc addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){
        [fallback invalidate];fallback=nil;
    }];
    ZMStartFeatures();
    resume();
}
