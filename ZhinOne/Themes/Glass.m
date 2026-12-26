#import "ZM.h"
UIVisualEffectView *ZMGlassPanel(void){
    if(UIAccessibilityIsReduceTransparencyEnabled()||!Prefs.animate)return nil;
    UIVisualEffect *fx=nil;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
    if(@available(iOS 26.0,*)){
        Class glass=NSClassFromString(@"UIGlassEffect");
        if(glass&&[glass respondsToSelector:@selector(effectWithStyle:)])
            fx=[UIGlassEffect effectWithStyle:(Prefs.clearGlass?UIGlassEffectStyleClear:UIGlassEffectStyleRegular)];
    }
#endif
    if(!fx)fx=[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
    UIVisualEffectView *panel=[[UIVisualEffectView alloc] initWithEffect:fx];
    panel.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    panel.userInteractionEnabled=NO;panel.accessibilityElementsHidden=YES;
    panel.accessibilityIdentifier=@"ZM17.material";
    return panel;
}
