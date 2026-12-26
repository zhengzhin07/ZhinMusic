#import "ZM.h"

UIColor *ZMColor(unsigned n){
    return [UIColor colorWithRed:((n>>16)&255)/255. green:((n>>8)&255)/255. blue:(n&255)/255. alpha:1];
}

static NSString *profile(ZMSkin mode){
    return [Domain stringByAppendingFormat:@".profile.%ld",(long)mode];
}
static NSDictionary *readSettings(NSString *key){
    NSDictionary *d=[NSUserDefaults.standardUserDefaults dictionaryForKey:key];
    return [d isKindOfClass:NSDictionary.class]?d:@{};
}
static double number(NSDictionary *d,NSString *key,double fallback){
    NSNumber *n=d[key];
    return [n isKindOfClass:NSNumber.class]&&isfinite(n.doubleValue)?n.doubleValue:fallback;
}
@implementation ZMPreferences
+ (instancetype)shared{
    static ZMPreferences *p;static dispatch_once_t once;
    dispatch_once(&once,^{p=[ZMPreferences new];[p restore];});
    return p;
}
- (void)reset{
    self.effects=YES;self.intensity=.72;self.theme=12;self.card=0;
    self.floating=NO;self.vinyl=NO;self.clearGlass=NO;self.custom=nil;self.revision++;
}
- (void)loadProfile:(ZMSkin)mode{
    self.mode=mode;
    [self reset];
    if(mode==ZMOriginal)return;
    NSDictionary *studio=readSettings(profile(ZMStudio));
    NSDictionary *glass=readSettings(profile(ZMGlass));
    NSDictionary *d=mode==ZMBoth?readSettings(profile(ZMBoth)):mode==ZMStudio?studio:glass;
    self.theme=(NSInteger)MAX(0,MIN(ZMThemeCount-1,number(studio,@"theme",12)));
    self.card=(NSInteger)MAX(0,MIN(4,number(studio,@"card",0)));
    self.vinyl=number(studio,@"vinyl",0)>.5;
    self.floating=number(studio,@"floating",0)>.5;
    self.clearGlass=number(glass,@"clearGlass",0)>.5;
    self.effects=number(d,@"effects",1)>.5;
    self.intensity=MAX(0,MIN(1,number(d,@"intensity",.72)));
    if([d[@"rgb"] isKindOfClass:NSNumber.class])self.custom=ZMColor([d[@"rgb"] unsignedIntValue]);
}
- (void)restore{
    NSDictionary *root=readSettings(Domain);
    double m=number(root,@"mode",ZMBoth);
    [self loadProfile:(m>=0&&m<=3)?(ZMSkin)m:ZMGlass];
}
- (UIColor *)accent{
    if(!self.custom)return (self.mode&ZMStudio)?ZMP(9):ZMColor(0xa2e6ff);
    CGFloat h=0,s=0,v=0,a=0;
    if(!(self.mode&ZMStudio)&&[self.custom getHue:&h saturation:&s brightness:&v alpha:&a])
        return [UIColor colorWithHue:h saturation:MIN(.53,s) brightness:MAX(.88,v) alpha:1];
    return self.custom;
}
- (BOOL)animate{
    return self.effects&&!UIAccessibilityIsReduceMotionEnabled()&&!NSProcessInfo.processInfo.lowPowerModeEnabled;
}
- (void)save{
    NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    NSMutableDictionary *d=[@{@"effects":@(self.effects),@"intensity":@(self.intensity)} mutableCopy];
    CGFloat r=0,g=0,b=0,a=0;
    if(self.custom&&[self.custom getRed:&r green:&g blue:&b alpha:&a])
        d[@"rgb"]=@((lround(MAX(0,MIN(1,r))*255)<<16)|(lround(MAX(0,MIN(1,g))*255)<<8)|lround(MAX(0,MIN(1,b))*255));
    if(self.mode!=ZMOriginal)[defaults setObject:d forKey:profile(self.mode)];
    if(self.mode&ZMStudio){
        NSMutableDictionary *studio=[readSettings(profile(ZMStudio)) mutableCopy];
        [studio addEntriesFromDictionary:@{@"theme":@(self.theme),@"card":@(self.card),@"vinyl":@(self.vinyl),@"floating":@(self.floating)}];
        [defaults setObject:studio forKey:profile(ZMStudio)];
    }
    if(self.mode&ZMGlass){
        NSMutableDictionary *glass=[readSettings(profile(ZMGlass)) mutableCopy];
        glass[@"clearGlass"]=@(self.clearGlass);
        [defaults setObject:glass forKey:profile(ZMGlass)];
    }
    [defaults setObject:@{@"mode":@(self.mode)} forKey:Domain];
    self.revision++;ZMRequest();
}
- (void)switchTo:(ZMSkin)mode{
    if(mode<ZMOriginal||mode>ZMBoth||mode==self.mode)return;
    [self save];[self loadProfile:mode];[self save];
}
@end
