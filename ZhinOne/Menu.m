#import "ZM.h"
static __weak UINavigationController *active;
BOOL ZMHasPanel(void){return active.presentingViewController||active.isBeingPresented;}
static NSString *const positionKey=@"ZM17.position";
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
@interface ZMThemeMenu:UIViewController<UIColorPickerViewControllerDelegate>
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UIStackView *stack;
@property(nonatomic,strong) UILabel *value;
@end
static UILabel *label(NSString *text,CGFloat size,BOOL strong){
    UILabel *l=[UILabel new];l.text=text;l.numberOfLines=0;l.font=[UIFont systemFontOfSize:size weight:strong?UIFontWeightBold:UIFontWeightMedium];
    l.textColor=strong?UIColor.whiteColor:ZMColor(0xc5c9da);return l;
}
static void fit(UIView *v,UIView *p,CGFloat margin){
    v.translatesAutoresizingMaskIntoConstraints=NO;
    [NSLayoutConstraint activateConstraints:@[[v.topAnchor constraintEqualToAnchor:p.topAnchor constant:margin],[v.bottomAnchor constraintEqualToAnchor:p.bottomAnchor constant:-margin],[v.leadingAnchor constraintEqualToAnchor:p.leadingAnchor constant:margin],[v.trailingAnchor constraintEqualToAnchor:p.trailingAnchor constant:-margin]]];
}
@implementation ZMThemeMenu
- (void)viewDidLoad{
    [super viewDidLoad];self.view.backgroundColor=ZMColor(0x0a1119);
    self.title=@"ZhinMusic";
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"Xong" style:UIBarButtonItemStyleDone target:self action:@selector(done)];
    self.scroll=[UIScrollView new];[self.view addSubview:self.scroll];fit(self.scroll,self.view,0);
    self.stack=[UIStackView new];self.stack.axis=UILayoutConstraintAxisVertical;self.stack.spacing=10;
    [self.scroll addSubview:self.stack];self.stack.translatesAutoresizingMaskIntoConstraints=NO;
    UILayoutGuide *guide=self.scroll.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[[self.stack.widthAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.widthAnchor constant:-36],[self.stack.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:18],[self.stack.topAnchor constraintEqualToAnchor:guide.topAnchor constant:14],[self.stack.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor constant:-44],[self.stack.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-18]]];
    [self refresh];
}
- (void)done{[self dismissViewControllerAnimated:YES completion:^{ZMRefresh();}];}
- (UIStackView *)row:(NSString *)title accessory:(UIView *)a{
    UIStackView *r=[[UIStackView alloc]initWithArrangedSubviews:@[label(title,15,YES),a]];
    r.alignment=UIStackViewAlignmentCenter;r.spacing=9;r.layoutMarginsRelativeArrangement=YES;r.layoutMargins=UIEdgeInsetsMake(9,15,9,13);
    r.backgroundColor=ZMColor(0x15212c);r.layer.cornerRadius=18;
    if(GlassOn){
        UIVisualEffectView *glass=ZMGlassPanel();
        if(glass){glass.layer.cornerRadius=18;glass.clipsToBounds=YES;[r insertSubview:glass atIndex:0];fit(glass,r,0);}
    }
    [r.heightAnchor constraintGreaterThanOrEqualToConstant:52].active=YES;
    [self.stack addArrangedSubview:r];return r;
}
- (void)toggle:(NSString *)title tag:(NSInteger)tag on:(BOOL)on{
    UISwitch *sw=[UISwitch new];sw.on=on;sw.tag=tag;sw.onTintColor=Studio?ZMColor(0x148676):ZMColor(0x2277ac);
    [sw addTarget:self action:@selector(change:) forControlEvents:UIControlEventValueChanged];
    [self row:title accessory:sw];
}
- (UIButton *)button:(NSString *)title tag:(NSInteger)tag{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tag=tag;
    b.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    b.tintColor=ZMColor(0xb4ddff);[b setTitle:title forState:UIControlStateNormal];
    [b.heightAnchor constraintGreaterThanOrEqualToConstant:42].active=YES;
    [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];return b;
}
- (void)refresh{
    for(UIView *v in self.stack.arrangedSubviews)[v removeFromSuperview];
    self.navigationController.navigationBar.tintColor=ZMColor(0xc2e6ff);
    UIButton *lyrics=[self button:@"Lời theo nhạc" tag:18];lyrics.backgroundColor=ZMColor(0x1b373d);lyrics.layer.cornerRadius=21;lyrics.tintColor=ZMColor(0xd2fff7);[lyrics setImage:[UIImage systemImageNamed:@"text.quote"] forState:UIControlStateNormal];[self.stack addArrangedSubview:lyrics];
    [self toggle:@"Liquid Glass" tag:1 on:GlassOn];
    [self toggle:@"Bảng màu Studio" tag:10 on:Studio];
    NSString *summary=Prefs.mode==ZMBoth?[NSString stringWithFormat:@"Kính kết hợp với %@",ZMPalette()[0]]:Studio?ZMPalette()[0]:GlassOn?@"Kính trên bố cục gốc":@"Đang dùng giao diện gốc";
    [self.stack addArrangedSubview:label(summary,16,YES)];
    [self.stack addArrangedSubview:label(@"Bật cả hai để phủ kính lên chủ đề Studio. Tắt cả hai để trở về giao diện gốc.",14,NO)];
    if(Prefs.mode==ZMOriginal)return;
    if(GlassOn){
        [self.stack addArrangedSubview:label(@"Chất liệu",19,YES)];
        UISegmentedControl *type=[[UISegmentedControl alloc]initWithItems:@[@"Kính tiêu chuẩn",@"Kính trong"]];type.tag=7;type.selectedSegmentIndex=Prefs.clearGlass;
        [type addTarget:self action:@selector(change:) forControlEvents:UIControlEventValueChanged];[self.stack addArrangedSubview:type];
        [self.stack addArrangedSubview:label(@"Đổi sắc kính trên thẻ nhạc, thanh điều hướng và cụm điều khiển. Ảnh bìa giữ nguyên chi tiết.",14,NO)];
    }
    if(Studio){
        [self.stack addArrangedSubview:label(@"Bộ sưu tập  ·  20 chủ đề",19,YES)];
        UIStackView *grid=nil;
        for(NSInteger i=0;i<20;i++){
            if(i%2==0){grid=[UIStackView new];grid.spacing=10;grid.distribution=UIStackViewDistributionFillEqually;[self.stack addArrangedSubview:grid];}
            NSArray *p=ZMChoices()[i];UIButton *b=[self button:@"" tag:100+i];
            b.accessibilityLabel=p[0];b.accessibilityIdentifier=[NSString stringWithFormat:@"ZM17.theme.%ld",(long)i];
            BOOL selected=i==Prefs.theme;
            b.backgroundColor=ZMColor([p[5] unsignedIntValue]);b.layer.cornerRadius=16;
            b.layer.borderColor=(selected?ZMColor(0x75feca):ZMColor([p[11] unsignedIntValue])).CGColor;
            b.layer.borderWidth=selected?1.5:0;
            if(selected)b.accessibilityTraits|=UIAccessibilityTraitSelected;
            UIStackView *inner=[UIStackView new];inner.axis=UILayoutConstraintAxisVertical;inner.spacing=7;inner.userInteractionEnabled=NO;
            [b addSubview:inner];fit(inner,b,11);
            UIStackView *chips=[UIStackView new];chips.distribution=UIStackViewDistributionFillEqually;chips.spacing=4;
            for(NSNumber *n in @[@2,@3,@4,@9,@10]){
                UIView *c=[UIView new];c.layer.cornerRadius=7;c.backgroundColor=ZMColor([p[n.integerValue] unsignedIntValue]);[chips addArrangedSubview:c];
            }
            [chips.heightAnchor constraintEqualToConstant:24].active=YES;[inner addArrangedSubview:chips];
            UILabel *t=label([NSString stringWithFormat:@"%@ %@",selected?@"✓":p[1],p[0]],13,YES);
            t.numberOfLines=1;t.adjustsFontSizeToFitWidth=YES;t.minimumScaleFactor=.72;t.textColor=ZMColor([p[7] unsignedIntValue]);
            [inner addArrangedSubview:t];[grid addArrangedSubview:b];
        }
        [self.stack addArrangedSubview:label(@"Kiểu thẻ bài hát",17,YES)];
        UISegmentedControl *cards=[[UISegmentedControl alloc]initWithItems:@[@"Gốc",@"Mờ",@"Đậm",@"Vàng",@"Neon"]];cards.selectedSegmentIndex=Prefs.card;cards.tag=8;
        [cards addTarget:self action:@selector(change:) forControlEvents:UIControlEventValueChanged];[self.stack addArrangedSubview:cards];
        [self toggle:@"Ảnh bìa dạng đĩa" tag:3 on:Prefs.vinyl];
        [self toggle:@"Nút tuỳ chỉnh nổi" tag:4 on:Prefs.floating];
        [self.stack addArrangedSubview:[self button:@"Đặt lại vị trí nút nổi" tag:6]];
    }
    UIButton *picker=[self button:@"Chọn" tag:5];picker.layer.cornerRadius=14;picker.backgroundColor=Prefs.accent;CGFloat red=0,green=0,blue=0,opacity=0;
    [Prefs.accent getRed:&red green:&green blue:&blue alpha:&opacity];
    picker.tintColor=(red*.21+green*.72+blue*.07<.54)?UIColor.whiteColor:ZMColor(0x10111a);
    [picker.widthAnchor constraintEqualToConstant:76].active=YES;
    [self row:@"Màu nhấn" accessory:picker];
    UISlider *slider=[UISlider new];slider.value=Prefs.intensity;slider.minimumTrackTintColor=Prefs.accent;
    [slider.widthAnchor constraintEqualToConstant:140].active=YES;
    [slider addTarget:self action:@selector(slide:) forControlEvents:UIControlEventValueChanged];
    UIStackView *line=[self row:@"" accessory:slider];self.value=(UILabel *)line.arrangedSubviews.firstObject;
    self.value.text=[NSString stringWithFormat:@"Sắc độ   %.0f%%",100*Prefs.intensity];
    [self toggle:GlassOn?@"Hiệu ứng kính":@"Bóng và ánh sáng" tag:2 on:Prefs.effects];
    [self.stack addArrangedSubview:label(@"Khi bật Giảm chuyển động hoặc Nguồn điện thấp, ứng dụng tự giảm hiệu ứng.",13,NO)];
    [self.stack addArrangedSubview:[self button:@"Đặt lại tuỳ chỉnh đang dùng" tag:9]];
    [self.stack addArrangedSubview:label(ZMReport(),13,NO)];
}
- (void)slide:(UISlider *)s{
    Prefs.intensity=s.value;self.value.text=[NSString stringWithFormat:@"Sắc độ   %.0f%%",100*s.value];[Prefs save];
}
- (void)change:(UIControl *)c{
    switch(c.tag){
        case 1:case 10:{
            NSInteger flag=c.tag==1?ZMGlass:ZMStudio;
            NSInteger mode=((UISwitch *)c).on?(Prefs.mode|flag):(Prefs.mode&~flag);
            [Prefs switchTo:(ZMSkin)mode];ZMRefresh();[self refresh];return;
        }
        case 2:Prefs.effects=((UISwitch *)c).on;break;
        case 3:Prefs.vinyl=((UISwitch *)c).on;break;
        case 4:Prefs.floating=((UISwitch *)c).on;break;
        case 7:Prefs.clearGlass=((UISegmentedControl *)c).selectedSegmentIndex==1;break;
        case 8:Prefs.card=((UISegmentedControl *)c).selectedSegmentIndex;break;
    }
    [Prefs save];ZMRefresh();
}
- (void)choose:(UIButton *)b{
    if(b.tag==18){[self.navigationController pushViewController:ZMLyricsController() animated:YES];return;}
    if(b.tag==5){
        UIColorPickerViewController *picker=[UIColorPickerViewController new];picker.supportsAlpha=NO;picker.selectedColor=Prefs.accent;picker.delegate=self;[self presentViewController:picker animated:YES completion:nil];return;
    }
    if(b.tag==6)[NSUserDefaults.standardUserDefaults removeObjectForKey:positionKey];
    if(b.tag==9)[Prefs reset];
    if(Studio&&b.tag>=100&&b.tag<120){Prefs.theme=b.tag-100;Prefs.custom=nil;}
    [Prefs save];ZMRefresh();[self refresh];
}
- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)c{Prefs.custom=c.selectedColor;[Prefs save];[self refresh];}
@end
void ZMShow(UIWindow *w){
    if(!w||ZMHasPanel())return;
    UIViewController *host=w.rootViewController;
    while(host.presentedViewController)host=host.presentedViewController;
    if(!host||host.isBeingDismissed||host.isBeingPresented||[host isKindOfClass:UIAlertController.class])return;
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:[ZMThemeMenu new]];
    nav.modalPresentationStyle=UIModalPresentationPageSheet;nav.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    nav.sheetPresentationController.detents=@[UISheetPresentationControllerDetent.mediumDetent,UISheetPresentationControllerDetent.largeDetent];
    nav.sheetPresentationController.selectedDetentIdentifier=UISheetPresentationControllerDetentIdentifierLarge;
    nav.sheetPresentationController.prefersGrabberVisible=YES;active=nav;
    ZMFloating(w,NO);
    [host presentViewController:nav animated:YES completion:nil];
}
