#import "ZM.h"
@implementation ZM17Surface @end
NSArray *ZMChoices(void){
    static NSArray *a;static dispatch_once_t once;
    dispatch_once(&once,^{a=@[
#include "Palette.inc"
        @[@"Liquid Glass",@"",@0x122637,@0x19223b,@0x050913,@0x131824,@0x253a51,@0xffffff,@0xbae4ff,@0xa2e6ff,@0xa996ff,@0xe7faff,@24,@1,@0.26,@10,@0,@"none",@NO],
    ];});return a;
}
NSArray *ZMPalette(void){return ZMChoices()[Studio?Prefs.theme:ZMThemeCount];}
UIColor *ZMP(NSInteger n){return ZMColor([ZMPalette()[n] unsignedIntValue]);}
static BOOL card(ZMRole r){return r==Song||r==Album||r==Queue;}
UIColor *ZMInk(ZMRole r){
    if(!Studio)return UIColor.whiteColor;
    if(r==Chip)return ZMColor(0x171219);
    if(card(r)&&Prefs.card==3)return UIColor.blackColor;
    return ZMP(7);
}
CGFloat ZMRound(ZMRole r,CGSize size){
    CGFloat h=MIN(size.width,size.height);
    if(r==Canvas||r==Seek||r==Player)return 0;
    if(r==Tab||r==Control||r==Play||r==Chip||r==Disc||r==Filter)return h*.5;
    if(r==Art)return MIN(h*.25,Studio?18:22);
    return MIN(h*.42,Studio?[ZMPalette()[12] doubleValue]:card(r)?19:26);
}
static id alpha(UIColor *color,CGFloat a){return (id)[color colorWithAlphaComponent:a].CGColor;}
static void pattern(UIView *host){
    NSString *mood=ZMPalette()[17];
    CAGradientLayer *light=[CAGradientLayer layer];light.name=@"ZM17.pattern";light.frame=host.bounds;
    light.type=kCAGradientLayerRadial;
    BOOL right=[mood isEqual:@"mist"]||[mood isEqual:@"eclipse"];
    CGFloat y=[mood isEqual:@"dawn"]?.62:[mood isEqual:@"mist"]?.34:.04;
    light.startPoint=CGPointMake(right?.98:.12,y);light.endPoint=CGPointMake(right?.06:1,y+.44);
    light.colors=@[alpha(Prefs.accent,.22*Prefs.intensity),alpha(ZMP(10),.07*Prefs.intensity),alpha(ZMP(10),0)];
    [host.layer addSublayer:light];
}
UIView *ZMPanel(CGRect rect,ZMRole r){
    BOOL big=r==Canvas||r==Player;
    ZM17Surface *base=[[ZM17Surface alloc]initWithFrame:rect];
    base.userInteractionEnabled=NO;base.accessibilityElementsHidden=YES;
    base.accessibilityIdentifier=@"ZM17.surface";
    base.layer.cornerCurve=kCACornerCurveContinuous;base.layer.cornerRadius=ZMRound(r,rect.size);
    base.clipsToBounds=YES;
    CAGradientLayer *g=[CAGradientLayer layer];g.frame=base.bounds;
    g.startPoint=CGPointMake(0,0);g.endPoint=CGPointMake(.95,1);
    CGFloat strength=Prefs.intensity;
    UIColor *a=Prefs.accent,*white=UIColor.whiteColor;
    if(big){
        g.colors=@[(id)ZMP(2).CGColor,(id)ZMP(3).CGColor,(id)ZMP(4).CGColor];
        if(!Studio){
            base.backgroundColor=ZMColor(0x05060b);
            g.colors=@[alpha(a,.21*strength),alpha(ZMP(3),.52),alpha(ZMP(4),1)];
        }
        [base.layer addSublayer:g];
        if(Studio)pattern(base);
        return base;
    }
    if(r==Control||r==Tab||(r==Play&&rect.size.width<54)||r==Header)return base;
    if(Studio){
        base.backgroundColor=ZMP(5);
        if(r==Chip)base.backgroundColor=UIColor.whiteColor;
        if(r==Tab||r==Control||r==Play)base.backgroundColor=ZMP(6);
        if(card(r)){
            if(Prefs.card==1&&!UIAccessibilityIsReduceTransparencyEnabled())base.backgroundColor=[ZMP(5) colorWithAlphaComponent:.77];
            if(Prefs.card==2)base.backgroundColor=ZMP(6);
            if(Prefs.card==3)g.colors=@[(id)ZMColor(0xffe98a).CGColor,(id)ZMColor(0xe9a329).CGColor];
            if(Prefs.card==4)g.colors=@[alpha(a,.22),alpha(ZMP(10),.1)];
        }
        if(!g.colors)g.colors=@[alpha(a,.065*strength),alpha(ZMP(10),.035*strength)];
        if(GlassOn){
            // Apply the chosen Studio palette over one adaptive glass backing.
            UIColor *surface=base.backgroundColor;
            BOOL light=[ZMPalette()[18] boolValue]||r==Chip;
            if(r!=Tab&&r!=Control&&r!=Chip&&r!=Filter){
                UIVisualEffectView *glass=ZMGlassPanel();
                if(glass){
                    base.backgroundColor=[surface colorWithAlphaComponent:.13];
                    glass.overrideUserInterfaceStyle=light?UIUserInterfaceStyleLight:UIUserInterfaceStyleDark;
                    glass.frame=base.bounds;[base addSubview:glass];
                    CALayer *veil=[CALayer layer];veil.frame=base.bounds;
                    veil.backgroundColor=[surface colorWithAlphaComponent:(light?.72:.26)+(Prefs.clearGlass?-.10:.04)].CGColor;
                    [base.layer addSublayer:veil];
                }
            }
            CAGradientLayer *reflection=[CAGradientLayer layer];reflection.frame=base.bounds;
            reflection.startPoint=CGPointMake(.04,0);reflection.endPoint=CGPointMake(.23,1);
            reflection.colors=@[alpha(white,.075),alpha(a,.025),alpha(ZMP(10),.015),alpha(white,.035)];
            [base.layer addSublayer:reflection];
            if(card(r)&&Prefs.card==3)g.opacity=.88;
        }
    }else{
        BOOL light=Prefs.clearGlass;
        BOOL reduced=UIAccessibilityIsReduceTransparencyEnabled()||!Prefs.animate;
        base.backgroundColor=[ZMColor(0x0a1020) colorWithAlphaComponent:reduced?.96:light?.14:.3];
        // Nested controls share the bar material. Their own optic rim avoids stacked backdrop blurs.
        if(r!=Tab&&r!=Control&&r!=Chip&&r!=Filter){
            UIVisualEffectView *glass=ZMGlassPanel();
            if(glass){glass.frame=base.bounds;[base addSubview:glass];}
        }
        g.startPoint=CGPointMake(.1,0);g.endPoint=CGPointMake(.29,1);
        g.locations=@[@0,@.16,@.64,@1];
        g.colors=@[alpha(white,.05+.05*strength),alpha(a,.025+.055*strength),alpha(ZMColor(0x070d1b),light?.05:.18),alpha(a,.09*strength)];
    }
    if(card(r)&&Prefs.card==0){base.alpha=.28;}
    [base.layer addSublayer:g];return base;
}
CALayer *ZMRim(CGRect rect,ZMRole r){
    CALayer *edge=[CALayer layer];edge.name=@"ZM17.edge";edge.frame=rect;
    edge.cornerRadius=ZMRound(r,rect.size);edge.cornerCurve=kCACornerCurveContinuous;edge.zPosition=4;
    if(r==Control||r==Tab||r==Header||(r==Play&&rect.size.width<54)||(card(r)&&Prefs.card==0))return edge;
    if(r==Seek){
        edge.backgroundColor=[Prefs.accent colorWithAlphaComponent:.4].CGColor;
        edge.frame=CGRectMake(CGRectGetMinX(rect),CGRectGetMaxY(rect)-1,rect.size.width,1);return edge;
    }
    if(Studio){
        BOOL bright=card(r)&&Prefs.card==4;
        edge.borderWidth=r==Disc?MAX(4,rect.size.width*.13):MIN([ZMPalette()[13] doubleValue],r==Art?1.5:3);
        edge.borderColor=(r==Disc?ZMColor(0x18141d):bright?Prefs.accent:ZMP(11)).CGColor;
        if(r==Disc){
            CALayer *ring=[CALayer layer];ring.frame=edge.bounds;ring.cornerRadius=edge.cornerRadius;
            ring.borderWidth=2;ring.borderColor=Prefs.accent.CGColor;[edge addSublayer:ring];
        }
        if(!GlassOn||r==Disc)return edge;
        edge.borderWidth=MIN(1.25,edge.borderWidth);
    }
    CAGradientLayer *shine=[CAGradientLayer layer];shine.frame=edge.bounds;
    shine.startPoint=CGPointMake(.18,0);shine.endPoint=CGPointMake(.79,1);
    shine.colors=@[alpha(UIColor.whiteColor,.42),alpha(Prefs.accent,.1),alpha(UIColor.whiteColor,.03),alpha(UIColor.whiteColor,.20)];
    CALayer *line=[CALayer layer];line.frame=shine.bounds;line.borderWidth=r==Art?.6:.5;line.cornerRadius=edge.cornerRadius;line.cornerCurve=kCACornerCurveContinuous;
    line.borderColor=UIColor.whiteColor.CGColor;shine.mask=line;[edge addSublayer:shine];
    return edge;
}
