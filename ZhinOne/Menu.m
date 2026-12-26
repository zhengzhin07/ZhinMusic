#import "ZM.h"
#import <PhotosUI/PhotosUI.h>

static __weak UINavigationController *active;
BOOL ZMHasPanel(void){return active.presentingViewController||active.isBeingPresented;}
static NSString *const positionKey=@"ZM17.position";
static NSString *const lookupKey=@"ZM18.textLookup";
static NSString *const version=@"20.0";

@interface ZM17Knob:UIButton
@property(nonatomic) BOOL moving;
@end
@implementation ZM17Knob
- (void)show{ZMShow(self.window);}
- (void)place:(CGPoint)p{
    if(!self.window)return;
    CGRect rect=UIEdgeInsetsInsetRect(self.window.bounds,self.window.safeAreaInsets);
    self.center=CGPointMake(MAX(30,MIN(rect.size.width-30,p.x)),MAX(CGRectGetMinY(rect)+78,MIN(CGRectGetMaxY(rect)-155,p.y)));
}
- (void)drag:(UIPanGestureRecognizer *)g{
    self.moving=g.state==UIGestureRecognizerStateBegan||g.state==UIGestureRecognizerStateChanged;
    CGPoint t=[g translationInView:self.window];[g setTranslation:CGPointZero inView:self.window];
    [self place:CGPointMake(self.center.x+t.x,self.center.y+t.y)];
    if(!self.moving)[NSUserDefaults.standardUserDefaults setObject:NSStringFromCGPoint(self.center) forKey:positionKey];
}
@end
void ZMFloating(UIWindow *window,BOOL visible){
    static ZM17Knob *k;
    if(!visible){[k removeFromSuperview];return;}
    if(!k){
        k=[[ZM17Knob alloc]initWithFrame:CGRectMake(0,0,48,48)];
        k.accessibilityLabel=@"Tuỳ chỉnh ZhinMusic";k.accessibilityIdentifier=@"ZM17.knob";
        [k setImage:[UIImage systemImageNamed:@"slider.horizontal.3"] forState:UIControlStateNormal];
        [k addTarget:k action:@selector(show) forControlEvents:UIControlEventTouchUpInside];
        [k addGestureRecognizer:[[UIPanGestureRecognizer alloc]initWithTarget:k action:@selector(drag:)]];
        k.layer.cornerRadius=24;k.layer.borderWidth=2.5;k.layer.shadowRadius=9;
    }
    if(k.superview!=window)[window addSubview:k];
    if(!k.moving){
        NSString *point=[NSUserDefaults.standardUserDefaults stringForKey:positionKey];
        [k place:point?CGPointFromString(point):CGPointMake(window.bounds.size.width-34,window.bounds.size.height*.42)];
    }
    k.backgroundColor=ZMColor(0x150b23);k.tintColor=UIColor.whiteColor;
    k.layer.borderColor=Prefs.accent.CGColor;k.layer.shadowColor=Prefs.accent.CGColor;
    k.layer.shadowOpacity=Prefs.animate?.82:0;
}

#pragma mark - Building blocks

static UILabel *label(NSString *text,CGFloat size,UIFontWeight weight,UIColor *color){
    UILabel *l=[UILabel new];l.text=text;l.numberOfLines=0;
    l.font=[UIFont systemFontOfSize:size weight:weight];l.textColor=color;return l;
}
static UIColor *dim(void){return ZMColor(0x9b9ba3);}
static void pin(UIView *v,UIView *p,UIEdgeInsets e){
    v.translatesAutoresizingMaskIntoConstraints=NO;
    [NSLayoutConstraint activateConstraints:@[[v.topAnchor constraintEqualToAnchor:p.topAnchor constant:e.top],[v.bottomAnchor constraintEqualToAnchor:p.bottomAnchor constant:-e.bottom],[v.leadingAnchor constraintEqualToAnchor:p.leadingAnchor constant:e.left],[v.trailingAnchor constraintEqualToAnchor:p.trailingAnchor constant:-e.right]]];
}
static void size(UIView *v,CGFloat w,CGFloat h){
    v.translatesAutoresizingMaskIntoConstraints=NO;
    [NSLayoutConstraint activateConstraints:@[[v.widthAnchor constraintEqualToConstant:w],[v.heightAnchor constraintEqualToConstant:h]]];
}
static UIView *glyph(NSString *symbol,unsigned top,unsigned bottom,CGFloat side){
    UIView *box=[UIView new];size(box,side,side);box.userInteractionEnabled=NO;
    CAGradientLayer *g=[CAGradientLayer layer];g.frame=CGRectMake(0,0,side,side);g.cornerRadius=side*.27;g.cornerCurve=kCACornerCurveContinuous;
    g.colors=@[(id)ZMColor(top).CGColor,(id)ZMColor(bottom).CGColor];[box.layer addSublayer:g];
    UIImageSymbolConfiguration *cfg=[UIImageSymbolConfiguration configurationWithPointSize:side*.46 weight:UIImageSymbolWeightSemibold];
    UIImageView *image=[[UIImageView alloc]initWithImage:[UIImage systemImageNamed:symbol withConfiguration:cfg]];
    image.tintColor=UIColor.whiteColor;image.contentMode=UIViewContentModeCenter;
    image.frame=CGRectMake(0,0,side,side);[box addSubview:image];return box;
}
static UIStackView *column(CGFloat spacing){
    UIStackView *s=[UIStackView new];s.axis=UILayoutConstraintAxisVertical;s.spacing=spacing;return s;
}
static UIStackView *card(CGFloat padding){
    UIStackView *s=column(padding);s.backgroundColor=ZMColor(0x151518);
    s.layer.cornerRadius=26;s.layer.cornerCurve=kCACornerCurveContinuous;
    s.layer.borderWidth=.5;s.layer.borderColor=[UIColor.whiteColor colorWithAlphaComponent:.09].CGColor;
    s.layoutMarginsRelativeArrangement=YES;s.layoutMargins=UIEdgeInsetsMake(padding,padding,padding,padding);
    return s;
}
static NSString *bannerPath(void){
    NSString *dir=NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,NSUserDomainMask,YES).firstObject;
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return [dir stringByAppendingPathComponent:@"ZhinMusic.banner.jpg"];
}

#pragma mark - Shared page

@interface ZMPage:UIViewController
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UIStackView *stack;
- (void)refresh;
@end
@implementation ZMPage
- (void)viewDidLoad{
    [super viewDidLoad];self.view.backgroundColor=ZMColor(0x2c2c2f);
    self.scroll=[UIScrollView new];self.scroll.alwaysBounceVertical=YES;
    [self.view addSubview:self.scroll];pin(self.scroll,self.view,UIEdgeInsetsZero);
    self.stack=column(10);[self.scroll addSubview:self.stack];
    self.stack.translatesAutoresizingMaskIntoConstraints=NO;
    UILayoutGuide *g=self.scroll.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[[self.stack.widthAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.widthAnchor constant:-32],[self.stack.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:16],[self.stack.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-16],[self.stack.topAnchor constraintEqualToAnchor:g.topAnchor constant:8],[self.stack.bottomAnchor constraintEqualToAnchor:g.bottomAnchor constant:-44]]];
    [self refresh];
}
- (void)viewWillAppear:(BOOL)animated{[super viewWillAppear:animated];[self refresh];}
- (void)refresh{
    for(UIView *v in self.stack.arrangedSubviews)[v removeFromSuperview];
    self.navigationController.navigationBar.tintColor=Prefs.accent;
}
- (void)apply{[Prefs save];ZMRefresh();[self refresh];}
- (void)heading:(NSString *)text{
    UILabel *l=label(text,17,UIFontWeightBold,UIColor.whiteColor);
    UIStackView *wrap=column(0);[wrap addArrangedSubview:l];
    wrap.layoutMarginsRelativeArrangement=YES;wrap.layoutMargins=UIEdgeInsetsMake(14,18,0,18);
    [self.stack addArrangedSubview:wrap];
}
- (void)note:(NSString *)text{
    UIStackView *wrap=column(0);[wrap addArrangedSubview:label(text,13,UIFontWeightRegular,dim())];
    wrap.layoutMarginsRelativeArrangement=YES;wrap.layoutMargins=UIEdgeInsetsMake(0,18,0,18);
    [self.stack addArrangedSubview:wrap];
}
- (UIButton *)row:(NSString *)title symbol:(NSString *)symbol colors:(const unsigned *)c value:(NSString *)value tag:(NSInteger)tag into:(UIStackView *)box{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=tag;
    b.accessibilityLabel=title;b.accessibilityValue=value;
    UIStackView *line=[[UIStackView alloc]initWithArrangedSubviews:@[glyph(symbol,c[0],c[1],34)]];
    line.alignment=UIStackViewAlignmentCenter;line.spacing=12;line.userInteractionEnabled=NO;
    UILabel *t=label(title,16,UIFontWeightMedium,UIColor.whiteColor);[line addArrangedSubview:t];
    if(value.length){
        UILabel *v=label(value,15,UIFontWeightRegular,dim());v.numberOfLines=1;v.textAlignment=NSTextAlignmentRight;
        [v setContentHuggingPriority:UILayoutPriorityDefaultLow-1 forAxis:UILayoutConstraintAxisHorizontal];
        [v setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
        [line addArrangedSubview:v];
    }
    UIImageView *next=[[UIImageView alloc]initWithImage:[UIImage systemImageNamed:@"chevron.right" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightBold]]];
    next.tintColor=ZMColor(0x55555c);
    [next setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [next setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [line addArrangedSubview:next];
    [b addSubview:line];pin(line,b,UIEdgeInsetsMake(10,14,10,14));
    [b.heightAnchor constraintGreaterThanOrEqualToConstant:56].active=YES;
    [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];
    if(box.arrangedSubviews.count){
        UIView *separator=[UIView new];separator.backgroundColor=[UIColor.whiteColor colorWithAlphaComponent:.1];
        [b addSubview:separator];separator.translatesAutoresizingMaskIntoConstraints=NO;
        [NSLayoutConstraint activateConstraints:@[[separator.topAnchor constraintEqualToAnchor:b.topAnchor],[separator.leadingAnchor constraintEqualToAnchor:b.leadingAnchor constant:60],[separator.trailingAnchor constraintEqualToAnchor:b.trailingAnchor],[separator.heightAnchor constraintEqualToConstant:.5]]];
    }
    [box addArrangedSubview:b];return b;
}
- (void)choose:(UIButton *)b{(void)b;}
@end

#pragma mark - Detail pages

@interface ZMThemePage:ZMPage @end
@implementation ZMThemePage
- (void)viewDidLoad{self.title=@"Bộ màu";[super viewDidLoad];}
- (void)refresh{
    [super refresh];
    [self note:Studio?[NSString stringWithFormat:@"Đang dùng: %@",ZMPalette()[0]]:@"Chọn một màu để bật bảng màu Studio."];
    UIStackView *grid=nil;
    for(NSInteger i=0;i<ZMThemeCount;i++){
        if(i%2==0){grid=[UIStackView new];grid.spacing=10;grid.distribution=UIStackViewDistributionFillEqually;[self.stack addArrangedSubview:grid];}
        NSArray *p=ZMChoices()[i];BOOL selected=Studio&&i==Prefs.theme;
        UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=100+i;
        b.accessibilityLabel=p[0];b.accessibilityIdentifier=[NSString stringWithFormat:@"ZM17.theme.%ld",(long)i];
        if(selected)b.accessibilityTraits|=UIAccessibilityTraitSelected;
        b.backgroundColor=ZMColor([p[2] unsignedIntValue]);b.layer.cornerRadius=18;b.layer.cornerCurve=kCACornerCurveContinuous;
        b.layer.borderColor=UIColor.whiteColor.CGColor;b.layer.borderWidth=selected?2:0;
        UIStackView *inner=column(8);inner.userInteractionEnabled=NO;[b addSubview:inner];pin(inner,b,UIEdgeInsetsMake(12,12,12,12));
        UIStackView *chips=[UIStackView new];chips.distribution=UIStackViewDistributionFillEqually;chips.spacing=5;
        for(NSNumber *n in @[@9,@10,@5,@4]){
            UIView *c=[UIView new];c.layer.cornerRadius=8;c.backgroundColor=ZMColor([p[n.integerValue] unsignedIntValue]);[chips addArrangedSubview:c];
        }
        [chips.heightAnchor constraintEqualToConstant:26].active=YES;[inner addArrangedSubview:chips];
        UILabel *t=label(selected?[@"✓ " stringByAppendingString:p[0]]:p[0],13,UIFontWeightBold,UIColor.whiteColor);
        t.numberOfLines=1;t.adjustsFontSizeToFitWidth=YES;t.minimumScaleFactor=.72;[inner addArrangedSubview:t];
        [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];
        [grid addArrangedSubview:b];
    }
}
- (void)choose:(UIButton *)b{
    if(!Studio)[Prefs switchTo:(ZMSkin)(Prefs.mode|ZMStudio)];
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:@"ZM20.autoColor"];Prefs.theme=b.tag-100;Prefs.custom=nil;[self apply];
}
@end

@interface ZMStylePage:ZMPage @property(nonatomic) NSInteger kind; @end
@implementation ZMStylePage
- (void)viewDidLoad{self.title=self.kind==7?@"Chất liệu kính":@"Thẻ bài hát";[super viewDidLoad];}
- (void)refresh{
    [super refresh];
    NSArray *names=self.kind==7?@[@"Kính tiêu chuẩn",@"Kính trong"]:@[@"Gốc",@"Mờ",@"Đậm",@"Vàng",@"Neon"];
    UISegmentedControl *s=[[UISegmentedControl alloc]initWithItems:names];s.tag=self.kind;
    s.selectedSegmentIndex=self.kind==7?(NSInteger)Prefs.clearGlass:Prefs.card;
    [s addTarget:self action:@selector(change:) forControlEvents:UIControlEventValueChanged];
    [s.heightAnchor constraintEqualToConstant:40].active=YES;[self.stack addArrangedSubview:s];
    [self note:self.kind==7?@"Đổi sắc kính trên thẻ nhạc, thanh điều hướng và cụm điều khiển.":@"Áp dụng cho thẻ bài hát khi bật bảng màu Studio."];
}
- (void)change:(UISegmentedControl *)s{
    ZMSkin needed=self.kind==7?ZMGlass:ZMStudio;
    NSInteger chosen=s.selectedSegmentIndex;
    if(!(Prefs.mode&needed))[Prefs switchTo:(ZMSkin)(Prefs.mode|needed)];
    if(self.kind==7)Prefs.clearGlass=chosen==1;else Prefs.card=chosen;
    [self apply];
}
@end

@interface ZMColorPage:ZMPage<UIColorPickerViewControllerDelegate>
@property(nonatomic,strong) UILabel *value;
@end
@implementation ZMColorPage
- (void)viewDidLoad{self.title=@"Màu nhấn và sắc độ";[super viewDidLoad];}
- (void)refresh{
    [super refresh];
    UIStackView *box=card(16);[self.stack addArrangedSubview:box];
    UIButton *picker=[UIButton buttonWithType:UIButtonTypeSystem];picker.tag=5;
    [picker setTitle:@"Chọn màu nhấn" forState:UIControlStateNormal];picker.titleLabel.font=[UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    picker.backgroundColor=Prefs.accent;picker.tintColor=ZMColor(0x10111a);picker.layer.cornerRadius=23;
    [picker.heightAnchor constraintEqualToConstant:46].active=YES;
    [picker addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];[box addArrangedSubview:picker];
    self.value=label(@"",15,UIFontWeightSemibold,UIColor.whiteColor);[box addArrangedSubview:self.value];
    UISlider *slider=[UISlider new];slider.value=Prefs.intensity;slider.minimumTrackTintColor=Prefs.accent;
    [slider addTarget:self action:@selector(slide:) forControlEvents:UIControlEventValueChanged];
    [slider addTarget:self action:@selector(apply) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside];
    [box addArrangedSubview:slider];[self slide:slider];
}
- (void)slide:(UISlider *)s{
    if(s.tracking){Prefs.intensity=s.value;[Prefs save];}
    self.value.text=[NSString stringWithFormat:@"Sắc độ   %.0f%%",100*s.value];
}
- (void)choose:(UIButton *)b{
    (void)b;
    UIColorPickerViewController *p=[UIColorPickerViewController new];p.supportsAlpha=NO;p.selectedColor=Prefs.accent;p.delegate=self;
    [self presentViewController:p animated:YES completion:nil];
}
- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)c{[NSUserDefaults.standardUserDefaults setBool:NO forKey:@"ZM20.autoColor"];Prefs.custom=c.selectedColor;[self apply];}
@end

UIViewController *ZMMenuPage(NSInteger tag){
    if(tag==30)return [ZMThemePage new];
    if(tag==31||tag==32){ZMStylePage *p=[ZMStylePage new];p.kind=tag==31?8:7;return p;}
    if(tag==33)return [ZMColorPage new];
    return ZMFeaturePage(tag);
}

#pragma mark - Home

@interface ZMThemeMenu:ZMPage<PHPickerViewControllerDelegate> @end
@implementation ZMThemeMenu
- (void)viewDidLoad{
    self.title=@"ZhinMusic";[super viewDidLoad];
    self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeAlways;
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(done)];
}
- (void)done{[self dismissViewControllerAnimated:YES completion:^{ZMRefresh();}];}

- (UIButton *)pill:(NSString *)title tag:(NSInteger)tag{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tag=tag;b.backgroundColor=UIColor.whiteColor;b.tintColor=ZMColor(0x111114);
    [b setTitle:title forState:UIControlStateNormal];b.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    b.titleLabel.adjustsFontSizeToFitWidth=YES;b.layer.cornerRadius=22;size(b,140,44);
    [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];return b;
}
- (void)hero{
    UIView *hero=[UIView new];hero.layer.cornerRadius=28;hero.layer.cornerCurve=kCACornerCurveContinuous;hero.clipsToBounds=YES;
    hero.backgroundColor=ZMPalette()?ZMColor([ZMPalette()[2] unsignedIntValue]):UIColor.darkGrayColor;
    [hero.heightAnchor constraintEqualToConstant:176].active=YES;
    UIImage *photo=[UIImage imageWithContentsOfFile:bannerPath()];
    if(photo){
        UIImageView *image=[[UIImageView alloc]initWithImage:photo];image.contentMode=UIViewContentModeScaleAspectFill;image.clipsToBounds=YES;
        [image setContentCompressionResistancePriority:1 forAxis:UILayoutConstraintAxisHorizontal];
        [image setContentCompressionResistancePriority:1 forAxis:UILayoutConstraintAxisVertical];
        [hero addSubview:image];pin(image,hero,UIEdgeInsetsZero);
        UIView *shade=[UIView new];shade.backgroundColor=[UIColor.blackColor colorWithAlphaComponent:.38];[hero addSubview:shade];pin(shade,hero,UIEdgeInsetsZero);
    }else{
        UILabel *z=label(@"Z",150,UIFontWeightBlack,[Prefs.accent colorWithAlphaComponent:.32]);
        [hero addSubview:z];z.translatesAutoresizingMaskIntoConstraints=NO;
        [NSLayoutConstraint activateConstraints:@[[z.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-20],[z.centerYAnchor constraintEqualToAnchor:hero.centerYAnchor]]];
    }
    NSString *song=ZMNowPlaying()[@"song"];
    UILabel *title=label(@"Góc của tôi",27,UIFontWeightHeavy,UIColor.whiteColor);
    UILabel *sub=label(song.length?song:@"Chưa phát bài nào",15,UIFontWeightMedium,UIColor.whiteColor);sub.numberOfLines=1;
    UIStackView *buttons=[[UIStackView alloc]initWithArrangedSubviews:@[[self pill:@"Lời theo nhạc" tag:18],[self pill:ZMIsFavorite(song,ZMNowPlaying()[@"artist"])?@"♥ Đã thích":@"♡ Yêu thích" tag:20]]];
    buttons.spacing=10;
    UIStackView *text=column(6);text.alignment=UIStackViewAlignmentLeading;
    [text addArrangedSubview:title];[text addArrangedSubview:sub];[text setCustomSpacing:18 afterView:sub];[text addArrangedSubview:buttons];
    [hero addSubview:text];text.translatesAutoresizingMaskIntoConstraints=NO;
    [NSLayoutConstraint activateConstraints:@[[text.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:18],[text.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-18],[text.bottomAnchor constraintEqualToAnchor:hero.bottomAnchor constant:-16]]];
    [self.stack addArrangedSubview:hero];
}
- (UIButton *)tile:(NSString *)title symbol:(NSString *)symbol tag:(NSInteger)tag on:(BOOL)on top:(unsigned)top bottom:(unsigned)bottom{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=tag;b.selected=on;
    b.accessibilityLabel=title;b.accessibilityValue=on?@"Đang bật":@"Đang tắt";
    b.backgroundColor=on?[ZMColor(bottom) colorWithAlphaComponent:.22]:ZMColor(0x29292e);
    b.layer.cornerRadius=18;b.layer.cornerCurve=kCACornerCurveContinuous;
    UIStackView *text=column(2);
    UILabel *t=label(title,15,UIFontWeightSemibold,UIColor.whiteColor);
    t.adjustsFontSizeToFitWidth=YES;t.minimumScaleFactor=.8;
    [text addArrangedSubview:t];
    [text addArrangedSubview:label(on?@"Đang bật":@"Đang tắt",13,UIFontWeightMedium,on?ZMColor(top):dim())];
    UIStackView *line=[[UIStackView alloc]initWithArrangedSubviews:@[glyph(symbol,top,bottom,38),text]];
    line.alignment=UIStackViewAlignmentCenter;line.spacing=10;line.userInteractionEnabled=NO;
    [b addSubview:line];pin(line,b,UIEdgeInsetsMake(12,11,12,8));
    [b.heightAnchor constraintGreaterThanOrEqualToConstant:80].active=YES;
    [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];return b;
}
- (UIButton *)square:(NSString *)title detail:(NSString *)detail symbol:(NSString *)symbol tag:(NSInteger)tag top:(unsigned)top bottom:(unsigned)bottom{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=tag;b.accessibilityLabel=title;
    b.backgroundColor=ZMColor(0x29292e);b.layer.cornerRadius=18;b.layer.cornerCurve=kCACornerCurveContinuous;
    UIStackView *inner=column(7);inner.alignment=UIStackViewAlignmentCenter;inner.userInteractionEnabled=NO;
    [inner addArrangedSubview:glyph(symbol,top,bottom,44)];
    UILabel *t=label(title,14,UIFontWeightSemibold,UIColor.whiteColor);t.numberOfLines=1;t.adjustsFontSizeToFitWidth=YES;t.minimumScaleFactor=.7;
    [inner addArrangedSubview:t];
    UILabel *d=label(detail.length?detail:@" ",12,UIFontWeightRegular,dim());d.numberOfLines=1;d.adjustsFontSizeToFitWidth=YES;d.minimumScaleFactor=.7;
    [inner addArrangedSubview:d];
    [b addSubview:inner];pin(inner,b,UIEdgeInsetsMake(14,6,10,6));
    [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];return b;
}
- (void)grid:(NSArray<UIView *> *)views columns:(NSUInteger)columns{
    UIStackView *box=card(12);UIStackView *line=nil;
    for(NSUInteger i=0;i<views.count;i++){
        if(i%columns==0){line=[UIStackView new];line.spacing=10;line.distribution=UIStackViewDistributionFillEqually;[box addArrangedSubview:line];}
        [line addArrangedSubview:views[i]];
    }
    [self.stack addArrangedSubview:box];
}
- (void)refresh{
    [super refresh];
    self.navigationController.navigationBar.prefersLargeTitles=YES;
    BOOL lookup=[NSUserDefaults.standardUserDefaults boolForKey:lookupKey];
    [self hero];
    [self heading:@"Bật tắt nhanh"];
    [self grid:@[
        [self tile:@"Liquid Glass" symbol:@"drop.fill" tag:1 on:GlassOn top:0x5ac8fa bottom:0x2b7fd4],
        [self tile:@"Màu Studio" symbol:@"paintpalette.fill" tag:10 on:Studio top:0xa78bfa bottom:0x6d45d9],
        [self tile:@"Hiệu ứng" symbol:@"sparkles" tag:2 on:Prefs.effects top:0xf5934a bottom:0xd9622b],
        [self tile:@"Ảnh đĩa than" symbol:@"opticaldisc.fill" tag:3 on:Studio&&Prefs.vinyl top:0xf06a62 bottom:0xc7372f],
        [self tile:@"Nút nổi" symbol:@"hand.tap.fill" tag:4 on:Studio&&Prefs.floating top:0x6bcf78 bottom:0x3f964c],
        [self tile:@"Tự tìm lời" symbol:@"text.magnifyingglass" tag:11 on:lookup top:0x62c6d6 bottom:0x3b899c],
        [self tile:@"Màu theo bìa" symbol:@"eyedropper" tag:12 on:ZMAutoColor() top:0xf277a8 bottom:0xc9457a],
        [self tile:@"Phiên âm lời" symbol:@"character.book.closed.fill" tag:13 on:[NSUserDefaults.standardUserDefaults boolForKey:@"ZM20.romanize"] top:0x6ea0f8 bottom:0x4a6fd1],
    ] columns:2];
    [self heading:@"Nghe nhạc"];
    [self grid:@[
        [self square:@"Hẹn giờ ngủ" detail:ZMSleepStatus() symbol:@"moon.zzz.fill" tag:40 top:0xa78bfa bottom:0x6d45d9],
        [self square:@"Lịch sử" detail:[NSString stringWithFormat:@"%lu bài",(unsigned long)ZMHistory().count] symbol:@"clock.fill" tag:41 top:0xf5934a bottom:0xd9622b],
        [self square:@"Thống kê" detail:@"" symbol:@"chart.bar.fill" tag:42 top:0x6bcf78 bottom:0x3f964c],
        [self square:@"Yêu thích" detail:[NSString stringWithFormat:@"%lu bài",(unsigned long)ZMFavorites().count] symbol:@"heart.fill" tag:43 top:0xf06a62 bottom:0xc7372f],
        [self square:@"Lời bài hát" detail:@"Mở" symbol:@"text.quote" tag:18 top:0x6ea0f8 bottom:0xc98cf2],
        [self square:@"Sao lưu" detail:@"Xuất, nhập" symbol:@"archivebox.fill" tag:45 top:0x62c6d6 bottom:0x3b899c],
    ] columns:3];
    [self heading:@"Giao diện"];
    [self grid:@[
        [self square:@"Bộ màu" detail:Studio?ZMPalette()[0]:@"Đang tắt" symbol:@"swatchpalette.fill" tag:30 top:0xf5934a bottom:0xd9622b],
        [self square:@"Thẻ bài hát" detail:@[@"Gốc",@"Mờ",@"Đậm",@"Vàng",@"Neon"][Prefs.card] symbol:@"rectangle.stack.fill" tag:31 top:0x6ea0f8 bottom:0xc98cf2],
        [self square:@"Kính" detail:GlassOn?(Prefs.clearGlass?@"Trong":@"Tiêu chuẩn"):@"Đang tắt" symbol:@"cube.transparent.fill" tag:32 top:0x62c6d6 bottom:0x3b899c],
        [self square:@"Màu nhấn" detail:[NSString stringWithFormat:@"%.0f%%",100*Prefs.intensity] symbol:@"eyedropper.halffull" tag:33 top:0xf06a62 bottom:0xc7372f],
        [self square:@"Ảnh nền" detail:@"Đầu trang" symbol:@"photo.fill" tag:19 top:0xa78bfa bottom:0x6d45d9],
        [self square:@"Lời đã lưu" detail:[NSString stringWithFormat:@"%lu bài",(unsigned long)ZMImportedCount()] symbol:@"music.note.list" tag:34 top:0x6bcf78 bottom:0x3f964c],
    ] columns:3];
    static const unsigned blue[]={0x6ea0f8,0xc98cf2},orange[]={0xf5934a,0xd9622b},teal[]={0x62c6d6,0x3b899c},green[]={0x6bcf78,0x3f964c},red[]={0xf06a62,0xc7372f},gray[]={0x8e8e99,0x66666f};
    [self heading:@"Lời bài hát"];
    UIStackView *words=card(0);[self.stack addArrangedSubview:words];
    NSInteger lyric=MAX(0,MIN(2,[NSUserDefaults.standardUserDefaults integerForKey:@"ZM20.lyricSize"]));
    [self row:@"Mở lời theo nhạc" symbol:@"text.quote" colors:blue value:nil tag:18 into:words];
    [self row:@"Cỡ chữ lời" symbol:@"textformat.size" colors:orange value:@[@"Nhỏ",@"Vừa",@"Lớn"][lyric] tag:46 into:words];
    [self row:@"Canh lời" symbol:@"text.aligncenter" colors:teal value:[NSUserDefaults.standardUserDefaults boolForKey:@"ZM20.lyricCenter"]?@"Giữa":@"Trái" tag:47 into:words];
    [self row:@"Xoá lời đã nhập" symbol:@"trash.fill" colors:red value:[NSString stringWithFormat:@"%lu bài",(unsigned long)ZMImportedCount()] tag:35 into:words];
    [self heading:@"Khác"];
    UIStackView *other=card(0);[self.stack addArrangedSubview:other];
    [self row:@"Đặt lại vị trí nút nổi" symbol:@"hand.point.up.left.fill" colors:orange value:nil tag:6 into:other];
    [self row:@"Đặt lại tuỳ chỉnh" symbol:@"arrow.counterclockwise" colors:green value:nil tag:9 into:other];
    [self row:@"Xuất thông tin lỗi" symbol:@"doc.text.magnifyingglass" colors:gray value:nil tag:36 into:other];
    [self row:@"Giới thiệu" symbol:@"info" colors:teal value:version tag:37 into:other];
    [self note:@"Mở lại màn hình này: giữ hai ngón tay khoảng 1 giây. Khi bật Giảm chuyển động hoặc Nguồn điện thấp, hiệu ứng tự giảm."];
}
- (void)ask:(NSString *)title message:(NSString *)message action:(NSString *)action handler:(dispatch_block_t)handler{
    UIAlertController *a=[UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    if(action)[a addAction:[UIAlertAction actionWithTitle:action style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){handler();}]];
    [a addAction:[UIAlertAction actionWithTitle:action?@"Huỷ":@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)choose:(UIButton *)b{
    NSInteger tag=b.tag;BOOL on=!b.selected;
    __weak typeof(self) weakSelf=self;
    switch(tag){
        case 1:case 10:{
            NSInteger flag=tag==1?ZMGlass:ZMStudio;
            [Prefs switchTo:(ZMSkin)(on?(Prefs.mode|flag):(Prefs.mode&~flag))];ZMRefresh();[self refresh];return;
        }
        case 2:Prefs.effects=on;break;
        case 3:case 4:
            // Both options only draw with a Studio palette, so switching one on also switches Studio on.
            if(on&&!Studio)[Prefs switchTo:(ZMSkin)(Prefs.mode|ZMStudio)];
            if(tag==3)Prefs.vinyl=on;else Prefs.floating=on;
            break;
        case 11:{
            if(!on){[NSUserDefaults.standardUserDefaults setBool:NO forKey:lookupKey];[self refresh];return;}
            [self ask:@"Tự tìm lời" message:@"Khi mở bảng lời, ZhinMusic gửi tên bài và nghệ sĩ tới LRCLIB." action:@"Bật" handler:^{
                [NSUserDefaults.standardUserDefaults setBool:YES forKey:lookupKey];[weakSelf refresh];
            }];return;
        }
        case 6:[NSUserDefaults.standardUserDefaults removeObjectForKey:positionKey];break;
        case 9:{
            [self ask:@"Đặt lại tuỳ chỉnh?" message:@"Màu, sắc độ và kiểu thẻ về mặc định." action:@"Đặt lại" handler:^{[Prefs reset];[weakSelf apply];}];return;
        }
        case 12:ZMSetAutoColor(on);[self refresh];return;
        case 13:[NSUserDefaults.standardUserDefaults setBool:on forKey:@"ZM20.romanize"];Prefs.revision++;break;
        case 20:{
            NSDictionary *now=ZMNowPlaying();
            if(![now[@"song"] length]){[self ask:@"Chưa phát bài nào" message:@"Phát một bài rồi thử lại." action:nil handler:nil];return;}
            ZMToggleFavorite(now[@"song"],now[@"artist"]);[self refresh];return;
        }
        case 46:case 47:{
            NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
            if(tag==46)[d setInteger:([d integerForKey:@"ZM20.lyricSize"]+1)%3 forKey:@"ZM20.lyricSize"];
            else [d setBool:![d boolForKey:@"ZM20.lyricCenter"] forKey:@"ZM20.lyricCenter"];
            break;
        }
        case 18:[self.navigationController pushViewController:ZMLyricsController() animated:YES];return;
        case 19:{
            PHPickerConfiguration *cfg=[PHPickerConfiguration new];cfg.filter=PHPickerFilter.imagesFilter;cfg.selectionLimit=1;
            PHPickerViewController *p=[[PHPickerViewController alloc]initWithConfiguration:cfg];p.delegate=self;
            [self presentViewController:p animated:YES completion:nil];return;
        }
        case 34:[self ask:@"Lời đã lưu" message:[NSString stringWithFormat:@"%lu bài. Nhập thêm bằng nút Nhập .lrc trong bảng lời.",(unsigned long)ZMImportedCount()] action:nil handler:nil];return;
        case 35:{
            [self ask:@"Xoá lời đã nhập?" message:@"Tất cả tệp LRC đã nhập sẽ bị xoá." action:@"Xoá" handler:^{ZMClearImports();[weakSelf refresh];}];return;
        }
        case 36:{
            NSString *info=[NSString stringWithFormat:@"ZhinMusic %@\niOS %@\n%@",version,UIDevice.currentDevice.systemVersion,ZMReport()];
            UIActivityViewController *share=[[UIActivityViewController alloc]initWithActivityItems:@[info] applicationActivities:nil];
            share.popoverPresentationController.sourceView=b;[self presentViewController:share animated:YES completion:nil];return;
        }
        case 37:[self ask:@"ZhinMusic" message:[NSString stringWithFormat:@"Phiên bản %@\nGiao diện và lời bài hát cho trình phát.\n%@",version,ZMReport()] action:nil handler:nil];return;
        default:{
            UIViewController *page=ZMMenuPage(tag);
            if(page)[self.navigationController pushViewController:page animated:YES];
            return;
        }
    }
    [self apply];
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results{
    [picker dismissViewControllerAnimated:YES completion:nil];
    NSItemProvider *item=results.firstObject.itemProvider;
    if(![item canLoadObjectOfClass:UIImage.class])return;
    __weak typeof(self) weakSelf=self;
    [item loadObjectOfClass:UIImage.class completionHandler:^(id<NSItemProviderReading> object,NSError *error){
        UIImage *image=(UIImage *)object;
        if(![image isKindOfClass:UIImage.class]||image.size.width<1)return;
        CGFloat scale=MIN(1,1200/MAX(image.size.width,image.size.height));
        CGSize target=CGSizeMake(image.size.width*scale,image.size.height*scale);
        UIGraphicsImageRendererFormat *format=UIGraphicsImageRendererFormat.defaultFormat;format.scale=1;
        NSData *data=[[[UIGraphicsImageRenderer alloc]initWithSize:target format:format] JPEGDataWithCompressionQuality:.85 actions:^(UIGraphicsImageRendererContext *context){
            [image drawInRect:CGRectMake(0,0,target.width,target.height)];
        }];
        [data writeToFile:bannerPath() atomically:YES];
        dispatch_async(dispatch_get_main_queue(),^{[weakSelf refresh];});
    }];
}
@end
void ZMShow(UIWindow *w){
    if(!w||ZMHasPanel())return;
    UIViewController *host=w.rootViewController;
    while(host.presentedViewController)host=host.presentedViewController;
    if(!host||host.isBeingDismissed||host.isBeingPresented||[host isKindOfClass:UIAlertController.class])return;
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:[ZMThemeMenu new]];
    nav.navigationBar.prefersLargeTitles=YES;
    nav.modalPresentationStyle=UIModalPresentationPageSheet;nav.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    nav.sheetPresentationController.detents=@[UISheetPresentationControllerDetent.mediumDetent,UISheetPresentationControllerDetent.largeDetent];
    nav.sheetPresentationController.selectedDetentIdentifier=UISheetPresentationControllerDetentIdentifierLarge;
    nav.sheetPresentationController.prefersGrabberVisible=YES;active=nav;
    ZMFloating(w,NO);
    [host presentViewController:nav animated:YES completion:nil];
}
