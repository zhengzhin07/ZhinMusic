#import "ZM.h"
#import <MediaPlayer/MediaPlayer.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>
#import <objc/message.h>

// Only read exact no-argument getters of the expected return type.
static BOOL readable(id obj,SEL sel,char type){
    if(!obj||![obj respondsToSelector:sel])return NO;
    Method m=class_getInstanceMethod([obj class],sel);
    if(!m||method_getNumberOfArguments(m)!=2)return NO;
    char t[16]={0};method_getReturnType(m,t,sizeof t);
    return t[0]==type;
}
static id objectValue(id obj,NSString *name){
    SEL sel=NSSelectorFromString(name);
    @try{if(readable(obj,sel,'@'))return ((id(*)(id,SEL))objc_msgSend)(obj,sel);}
    @catch(NSException *ex){}
    return nil;
}
static double clockValue(id obj,NSString *name){
    SEL sel=NSSelectorFromString(name);
    @try{if(readable(obj,sel,'d')){
        double t=((double(*)(id,SEL))objc_msgSend)(obj,sel);
        if(isfinite(t)&&t>=0&&t<86400)return t;
    }}@catch(NSException *ex){}
    return -1;
}
static NSString *trim(id s){
    if([s isKindOfClass:NSAttributedString.class])s=[s string];
    return [s isKindOfClass:NSString.class]?[s stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]:@"";
}
static NSString *normalized(id s){
    return [trim(s).lowercaseString precomposedStringWithCanonicalMapping];
}
NSArray *ZMLines(NSString *lrc){
    if(![lrc isKindOfClass:NSString.class]||lrc.length>256000)return @[];
    NSRegularExpression *clock=[NSRegularExpression regularExpressionWithPattern:@"\\[([0-9]{1,3}):([0-5][0-9])(?:[.:]([0-9]{1,3}))?\\]" options:0 error:nil];
    NSRegularExpression *offset=[NSRegularExpression regularExpressionWithPattern:@"\\[offset:\\s*([+-]?[0-9]{1,6})\\]" options:NSRegularExpressionCaseInsensitive error:nil];
    NSTextCheckingResult *tag=[offset firstMatchInString:lrc options:0 range:NSMakeRange(0,lrc.length)];
    double shift=tag?[lrc substringWithRange:[tag rangeAtIndex:1]].doubleValue/1000.:0;
    NSMutableArray *all=[NSMutableArray array];
    for(NSString *line in [lrc componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]){
        if(!line.length||line.length>2048)continue;
        NSArray *stamps=[clock matchesInString:line options:0 range:NSMakeRange(0,line.length)];
        NSTextCheckingResult *end=stamps.lastObject;if(!end)continue;
        NSString *words=trim([line substringFromIndex:NSMaxRange(end.range)]);
        if(words.length>600)continue;
        for(NSTextCheckingResult *stamp in stamps){
            NSRange fraction=[stamp rangeAtIndex:3];
            double t=[line substringWithRange:[stamp rangeAtIndex:1]].doubleValue*60+[line substringWithRange:[stamp rangeAtIndex:2]].doubleValue;
            if(fraction.location!=NSNotFound)t+=[line substringWithRange:fraction].doubleValue/pow(10,fraction.length);
            [all addObject:@[@(MAX(0,t-shift)),words]];
            if(all.count>1800)return @[];
        }
    }
    [all sortWithOptions:NSSortStable usingComparator:^NSComparisonResult(NSArray *a,NSArray *b){return [a[0] compare:b[0]];}];
    NSMutableArray *out=[NSMutableArray array];BOOL hasWords=NO;
    for(NSArray *item in all){
        NSString *word=item[1];NSArray *prev=out.lastObject;
        if(word.length)hasWords=YES;
        if(prev&&[prev[0] isEqual:item[0]]){
            if(word.length&&![word isEqual:prev[1]]&&[prev[1] length]<700)
                out[out.count-1]=@[item[0],[prev[1] length]?[NSString stringWithFormat:@"%@\n%@",prev[1],word]:word];
        }else [out addObject:item];
    }
    return hasWords?out:@[];
}
NSInteger ZMActive(NSArray *lines,double seconds){
    if(!isfinite(seconds)||seconds<0)return -1;
    NSInteger l=0,r=lines.count;
    while(l<r){NSInteger mid=(l+r)/2;if([lines[mid][0] doubleValue]<=seconds)l=mid+1;else r=mid;}
    return l-1;
}
NSString *ZMPickLyrics(NSArray *records,NSString *song,NSString *artist,double duration){
    if(![records isKindOfClass:NSArray.class]||!song.length||!artist.length)return nil;
    NSString *best=nil;double diff=DBL_MAX;
    for(NSDictionary *row in records){
        if(![row isKindOfClass:NSDictionary.class]||![normalized(row[@"trackName"]) isEqual:normalized(song)]||
           ![normalized(row[@"artistName"]) isEqual:normalized(artist)])continue;
        NSString *lrc=trim(row[@"syncedLyrics"]);
        if(!lrc.length||lrc.length>256000)continue;
        NSNumber *length=row[@"duration"];if(![length isKindOfClass:NSNumber.class])continue;
        double gap=duration>0?fabs(length.doubleValue-duration):0;
        if(gap<=4&&gap<diff&&ZMLines(lrc).count){best=lrc;diff=gap;}
    }
    return best;
}
// Saved lyrics are kept per recording length, so a live take and a studio take
// with the same title no longer overwrite each other. Old string entries still load.
static NSArray *versions(id entry){
    if([entry isKindOfClass:NSString.class])return @[@{@"lrc":entry,@"length":@0}];
    NSMutableArray *out=[NSMutableArray array];
    if([entry isKindOfClass:NSArray.class])for(id row in entry)
        if([row isKindOfClass:NSDictionary.class]&&[row[@"lrc"] isKindOfClass:NSString.class]&&[row[@"length"] isKindOfClass:NSNumber.class])[out addObject:row];
    return out;
}
NSString *ZMSavedLyrics(id entry,double duration){
    NSArray *all=versions(entry);
    if(duration<=0)return all.lastObject[@"lrc"];
    NSString *best=nil,*unknown=nil;double diff=4;
    for(NSDictionary *row in all){
        double length=[row[@"length"] doubleValue];
        if(length<=0){unknown=row[@"lrc"];continue;}
        if(fabs(length-duration)<=diff){diff=fabs(length-duration);best=row[@"lrc"];}
    }
    return best?:unknown;
}
NSArray *ZMStoreLyrics(id entry,NSString *lrc,double duration){
    NSDictionary *added=@{@"lrc":lrc,@"length":@(MAX(0,duration))};
    if(duration<=0)return @[added];
    NSMutableArray *out=[NSMutableArray array];
    for(NSDictionary *row in versions(entry)){
        double length=[row[@"length"] doubleValue];
        if(length<=0||fabs(length-duration)>4)[out addObject:row];
    }
    [out addObject:added];
    while(out.count>4)[out removeObjectAtIndex:0];
    return out;
}
static __weak UIView *full,*mini,*scrubber,*cover;
static __weak UIViewController *watchController;
static NSString *labelText(NSString *getter){
    id label=objectValue(full,getter);
    return trim(objectValue(label,@"text"));
}
// Now Playing can publish elapsed time only at transport changes.
// Never extrapolate without an explicit playback rate. Native view times always win.
static double elapsedForMetadata(NSDictionary *mp,NSString *song,NSString *artist){
    static NSString *lastSong,*lastArtist;
    static double anchor=-1,stamp,rate;
    NSNumber *elapsed=mp[MPNowPlayingInfoPropertyElapsedPlaybackTime],*speed=mp[MPNowPlayingInfoPropertyPlaybackRate];
    if(![elapsed isKindOfClass:NSNumber.class]||!isfinite(elapsed.doubleValue)||elapsed.doubleValue<0)return -1;
    double now=CACurrentMediaTime(),r=[speed isKindOfClass:NSNumber.class]?speed.doubleValue:0;
    if(!isfinite(r)||r<0||r>4)r=0;
    if(![lastSong isEqual:song]||![lastArtist isEqual:artist]||elapsed.doubleValue!=anchor||r!=rate){
        lastSong=[song copy];lastArtist=[artist copy];anchor=elapsed.doubleValue;rate=r;stamp=now;
    }
    return anchor+MAX(0,now-stamp)*rate;
}
static NSDictionary *snapshot(void){
    NSDictionary *mp=MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
    NSString *song=trim(objectValue(watchController,@"videoTitle"));
    NSString *artist=trim(objectValue(watchController,@"videoArtist"));
    if(!song.length)song=labelText(@"titleLabel");
    if(!song.length)song=trim(mp[MPMediaItemPropertyTitle]);
    BOOL matches=[normalized(song) isEqual:normalized(mp[MPMediaItemPropertyTitle])];
    if(!artist.length&&matches)artist=trim(mp[MPMediaItemPropertyArtist]);
    if(!artist.length)artist=labelText(@"bylineLabel");
    double time=clockValue(full,@"mediaTime"),duration=clockValue(full,@"totalTime");
    for(UIView *v in @[scrubber?:NSNull.null,mini?:NSNull.null]){
        if(time<0)time=clockValue(v,@"playbackMediaTime");
        if(duration<=0)duration=clockValue(v,@"totalTime");
    }
    if(matches){
        NSNumber *length=mp[MPMediaItemPropertyPlaybackDuration];
        if(time<0)time=elapsedForMetadata(mp,song,artist);
        if(duration<=0&&[length isKindOfClass:NSNumber.class])duration=length.doubleValue;
    }
    if(!isfinite(time)||time>86400)time=-1;
    if(song.length>300||artist.length>300)song=@"";
    NSString *key=song.length?[NSString stringWithFormat:@"%@\u241F%@",normalized(song),normalized(artist)]:@"";
    return @{@"key":key,@"song":song,@"artist":artist,@"time":@(time),@"length":@(duration)};
}
static NSString *const offsets=@"ZM20.offsets";
// 0 small, 1 medium (default), 2 large.
NSInteger ZMLyricSize(void){
    id n=[NSUserDefaults.standardUserDefaults objectForKey:@"ZM20.lyricSize"];
    return [n isKindOfClass:NSNumber.class]?MAX(0,MIN(2,[n integerValue])):1;
}
static double lyricOffset(NSString *key){
    id n=key.length?[NSUserDefaults.standardUserDefaults dictionaryForKey:offsets][key]:nil;
    return [n isKindOfClass:NSNumber.class]&&isfinite([n doubleValue])?MAX(-30,MIN(30,[n doubleValue])):0;
}
// Latin reading for lines in other scripts; nil when the line is already Latin.
NSString *ZMRomanize(NSString *line){
    BOOL foreign=NO;
    for(NSUInteger i=0;i<line.length;i++){
        unichar c=[line characterAtIndex:i];
        if((c>=0x0400&&c<0x1E00)||(c>=0x3040&&c<0xD7B0)){foreign=YES;break;}
    }
    if(!foreign)return nil;
    NSString *latin=[line stringByApplyingTransform:NSStringTransformToLatin reverse:NO];
    return latin.length&&![latin isEqual:line]?latin:nil;
}
static NSString *const online=@"ZM18.textLookup";
static NSString *const imports=@"ZM18.imports";
static NSTimeInterval nextLookup;
NSUInteger ZMImportedCount(void){return [NSUserDefaults.standardUserDefaults dictionaryForKey:imports].count;}
void ZMClearImports(void){[NSUserDefaults.standardUserDefaults removeObjectForKey:imports];}
NSDictionary *ZMNowPlaying(void){return snapshot();}
static NSCache *recent(void){
    static NSCache *c;static dispatch_once_t once;
    dispatch_once(&once,^{c=[NSCache new];c.countLimit=24;});return c;
}
static void worker(dispatch_block_t block){dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),block);}
static void ui(dispatch_block_t block){dispatch_async(dispatch_get_main_queue(),block);}
@interface ZM18Words:UIView<UITableViewDelegate,UITableViewDataSource,UIDocumentPickerDelegate>
@property(nonatomic,strong) UITableView *table;
@property(nonatomic,strong) UILabel *status,*empty;
@property(nonatomic,strong) UIButton *lookup,*file,*close;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic,strong) NSURLSessionDataTask *task;
@property(nonatomic,strong) NSArray *lines;
@property(nonatomic,copy) NSString *key,*fileKey,*source;
@property(nonatomic) NSInteger current,generation;
@property(nonatomic) double length,fileLength;
@property(nonatomic) BOOL isSheet;
@property(nonatomic) NSTimeInterval holdUntil;
-(void)tick;
@end
static ZM18Words *inlineWords;
static UIButton *trigger;
static UIViewController *presenter(UIView *v){
    UIViewController *p=v.window.rootViewController;
    while(p.presentedViewController)p=p.presentedViewController;
    return p;
}
static UIButton *button(NSString *title,id owner,SEL sel){
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tintColor=UIColor.whiteColor;
    [b setTitle:title forState:UIControlStateNormal];b.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    b.titleLabel.adjustsFontSizeToFitWidth=YES;
    [b addTarget:owner action:sel forControlEvents:UIControlEventTouchUpInside];return b;
}
@implementation ZM18Words
-(instancetype)initWithFrame:(CGRect)frame{
    if((self=[super initWithFrame:frame])){
        self.accessibilityIdentifier=@"ZM18.lyrics";self.clipsToBounds=YES;
        self.layer.cornerRadius=25;self.layer.cornerCurve=kCACornerCurveContinuous;
        UIVisualEffectView *glass=GlassOn?ZMGlassPanel():nil;
        self.backgroundColor=[ZMColor(0x07121c) colorWithAlphaComponent:glass?.33:1];
        if(glass){glass.frame=self.bounds;glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;[self addSubview:glass];}
        UIView *wash=[[UIView alloc]initWithFrame:self.bounds];wash.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        wash.backgroundColor=[ZMP(3) colorWithAlphaComponent:.68];wash.userInteractionEnabled=NO;[self addSubview:wash];
        self.status=[UILabel new];self.status.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];self.status.textColor=ZMColor(0xddebf2);self.status.adjustsFontSizeToFitWidth=YES;self.status.minimumScaleFactor=.75;
        [self addSubview:self.status];
        self.table=[[UITableView alloc]initWithFrame:CGRectZero style:UITableViewStylePlain];
        self.table.backgroundColor=UIColor.clearColor;self.table.separatorStyle=UITableViewCellSeparatorStyleNone;self.table.showsVerticalScrollIndicator=NO;
        self.table.delegate=self;self.table.dataSource=self;self.table.allowsSelection=NO;
        self.table.estimatedRowHeight=58;self.table.rowHeight=UITableViewAutomaticDimension;
        [self addSubview:self.table];
        self.empty=[UILabel new];self.empty.textAlignment=NSTextAlignmentCenter;self.empty.numberOfLines=0;
        self.empty.textColor=UIColor.whiteColor;self.empty.font=[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
        self.empty.adjustsFontSizeToFitWidth=YES;self.empty.minimumScaleFactor=.72;
        [self addSubview:self.empty];
        self.lookup=button(@"Tìm lời",self,@selector(options));self.file=button(@"Nhập .lrc",self,@selector(pick));
        self.close=button(@"",self,@selector(hide));self.close.accessibilityLabel=@"Đóng lời bài hát";
        [self.close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
        [self addSubview:self.close];[self addSubview:self.lookup];[self addSubview:self.file];self.current=-1;
    }return self;
}
-(void)layoutSubviews{
    [super layoutSubviews];CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    self.close.hidden=self.isSheet;self.close.frame=CGRectMake(w-46,0,44,44);
    self.status.frame=CGRectMake(17,0,MAX(0,w-(self.isSheet?32:62)),44);
    self.table.frame=CGRectMake(0,43,w,MAX(0,h-87));
    self.empty.frame=CGRectInset(self.table.frame,16,4);
    CGFloat pad=self.table.bounds.size.height*.38;
    self.table.contentInset=UIEdgeInsetsMake(pad,0,pad,0);
    self.lookup.frame=CGRectMake(5,h-44,w*.55-5,44);self.file.frame=CGRectMake(w*.55,h-44,w*.45-5,44);
}
-(void)hide{
    [self removeFromSuperview];trigger.hidden=NO;
    if(self==inlineWords)inlineWords=nil;
}
-(void)didMoveToWindow{
    [super didMoveToWindow];[self.timer invalidate];self.timer=nil;
    if(!self.window){[self.task cancel];self.task=nil;self.generation++;self.key=nil;return;}
    __weak typeof(self) weakSelf=self;
    self.timer=[NSTimer scheduledTimerWithTimeInterval:.2 repeats:YES block:^(NSTimer *t){[weakSelf tick];}];
    [self tick];
}
-(void)dealloc{[_timer invalidate];[_task cancel];}
-(void)scrollViewWillBeginDragging:(UIScrollView *)scrollView{self.holdUntil=CACurrentMediaTime()+4;}
-(void)centerLine{
    if(self.current<0||self.current>=(NSInteger)self.lines.count||self.table.dragging||self.table.decelerating)return;
    [self.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:self.current inSection:0] atScrollPosition:UITableViewScrollPositionMiddle animated:Prefs.animate];
}
-(void)tick{
    if(!self.window||UIApplication.sharedApplication.applicationState!=UIApplicationStateActive)return;
    NSDictionary *now=snapshot();NSString *key=now[@"key"];
    double length=[now[@"length"] doubleValue];
    if(![self.key isEqual:key]||(length>0&&fabs(length-self.length)>4)){
        self.length=length;
        [self.task cancel];self.task=nil;self.generation++;self.key=key;self.lines=@[];self.current=-1;self.holdUntil=0;
        [self.table reloadData];[self load:now];return;
    }
    if(!self.lines.count)return;
    double t=[now[@"time"] doubleValue];if(t>=0)t=MAX(0,t+lyricOffset(self.key));NSInteger i=ZMActive(self.lines,t);
    NSString *stamp=t>=0?[NSString stringWithFormat:@"%02ld:%02ld",(long)t/60,(long)t%60]:@"Chờ thời gian";
    self.status.text=[NSString stringWithFormat:@"%@  ·  %@",stamp,self.isSheet?now[@"song"]:self.source];
    if(self.current!=i){
        self.current=i;
        for(UITableViewCell *cell in self.table.visibleCells)[self style:cell row:[self.table indexPathForCell:cell].row];
        if(!self.holdUntil)[self centerLine];
        if(i<0)[self.table setContentOffset:CGPointMake(0,-self.table.contentInset.top) animated:NO];
    }
    if(self.holdUntil>0&&CACurrentMediaTime()>=self.holdUntil&&!self.table.dragging&&!self.table.decelerating){self.holdUntil=0;[self centerLine];}
}
-(void)use:(NSArray *)lines source:(NSString *)source{
    self.empty.hidden=lines.count>0;self.lines=lines;self.source=source;self.current=-1;[self.table reloadData];[self.table layoutIfNeeded];[self tick];
}
-(void)load:(NSDictionary *)now{
    self.empty.hidden=NO;self.empty.text=@"♪";
    BOOL enabled=[NSUserDefaults.standardUserDefaults boolForKey:online];
    [self.lookup setTitle:enabled?@"LRCLIB  ···":@"Tuỳ chọn lời" forState:UIControlStateNormal];
    if(!self.key.length){self.status.text=@"Mở một bài hát để bắt đầu";return;}
    NSString *saved=ZMSavedLyrics([NSUserDefaults.standardUserDefaults dictionaryForKey:imports][self.key],self.length);
    NSInteger token=self.generation;NSString *key=self.key;
    if(saved.length){
        self.status.text=@"Đang đọc lời…";
        __weak typeof(self) weakSelf=self;
        worker(^{NSArray *lines=ZMLines(saved);ui(^{if(weakSelf.generation==token)[weakSelf use:lines source:@"LRC"];});});return;
    }
    if(!enabled){self.status.text=now[@"song"];self.empty.text=@"Bật tự tìm lời để theo từng câu, hoặc nhập lời từ Tệp.";return;}
    if(![now[@"artist"] length]){self.status.text=@"Thiếu tên nghệ sĩ • Dùng LRC";return;}
    NSString *cacheKey=[key stringByAppendingFormat:@"\u241F%.0f",self.length];
    NSArray *cached=[recent() objectForKey:cacheKey];
    if(cached){[self use:cached source:@"LRCLIB"];return;}
    self.status.text=@"Đang tìm lời có mốc giờ…";
    __weak typeof(self) weakSelf=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,650*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        if(weakSelf.generation==token&&weakSelf.window&&[NSUserDefaults.standardUserDefaults boolForKey:online])[weakSelf search:now token:token];
    });
}
-(void)search:(NSDictionary *)now token:(NSInteger)token{
    if(nextLookup>CACurrentMediaTime()){self.status.text=@"Thử lại sau ít phút";return;}
    NSString *song=now[@"song"],*artist=now[@"artist"],*key=now[@"key"];double duration=[now[@"length"] doubleValue];
    NSURLComponents *c=[NSURLComponents componentsWithString:@"https://lrclib.net/api/search"];
    c.queryItems=@[[NSURLQueryItem queryItemWithName:@"track_name" value:song],[NSURLQueryItem queryItemWithName:@"artist_name" value:artist]];
    c.percentEncodedQuery=[c.percentEncodedQuery stringByReplacingOccurrencesOfString:@"+" withString:@"%2B"];
    if(!c.URL){self.status.text=@"Tên bài không hợp lệ";return;}
    NSMutableURLRequest *req=[NSMutableURLRequest requestWithURL:c.URL];
    [req setValue:@"ZhinMusic v19 (https://github.com/zhengzhin07/ZhinMusic)" forHTTPHeaderField:@"User-Agent"];
    NSURLSessionConfiguration *cfg=NSURLSessionConfiguration.ephemeralSessionConfiguration;
    cfg.HTTPCookieStorage=nil;cfg.URLCredentialStorage=nil;cfg.URLCache=nil;cfg.timeoutIntervalForResource=12;
    NSURLSession *session=[NSURLSession sessionWithConfiguration:cfg];
    __weak typeof(self) weakSelf=self;
    self.task=[session dataTaskWithRequest:req completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
        NSHTTPURLResponse *http=[response isKindOfClass:NSHTTPURLResponse.class]?(NSHTTPURLResponse *)response:nil;
        NSInteger code=http.statusCode;
        id rows=code==200&&data.length>0&&data.length<=4000000?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
        NSArray *lines=ZMLines(ZMPickLyrics(rows,song,artist,duration));
        ui(^{
            if(code==429)nextLookup=CACurrentMediaTime()+MAX(60,[[http valueForHTTPHeaderField:@"Retry-After"] doubleValue])+arc4random_uniform(7);
            ZM18Words *v=weakSelf;if(!v||token!=v.generation||![NSUserDefaults.standardUserDefaults boolForKey:online])return;
            v.task=nil;
            if(lines.count){[recent() setObject:lines forKey:[key stringByAppendingFormat:@"\u241F%.0f",v.length]];[v use:lines source:@"LRCLIB"];}
            else {v.status.text=song;v.empty.text=code==429?@"Thử lại sau ít phút":error||code!=200?@"Chưa kết nối được. Chạm LRCLIB để thử lại.":@"Chưa có lời khớp. Bạn có thể nhập tệp LRC.";}
        });
    }];
    [self.task resume];[session finishTasksAndInvalidate];
}
-(void)options{
    BOOL enabled=[NSUserDefaults.standardUserDefaults boolForKey:online];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Lời theo nhạc" message:@"Khi bật và mở bảng lời, ZhinMusic gửi tên bài và nghệ sĩ tới LRCLIB để tìm lời có mốc thời gian. Ưu tiên tệp LRC đã nhập." preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf=self;
    [a addAction:[UIAlertAction actionWithTitle:enabled?@"Tắt tra cứu":@"Bật tự tìm lời" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        [NSUserDefaults.standardUserDefaults setBool:!enabled forKey:online];weakSelf.key=nil;[weakSelf tick];
    }]];
    if(enabled)[a addAction:[UIAlertAction actionWithTitle:@"Thử lại" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){weakSelf.key=nil;[weakSelf tick];}]];
    if(self.key.length&&[NSUserDefaults.standardUserDefaults dictionaryForKey:imports][self.key]){
        NSString *key=self.key;
        [a addAction:[UIAlertAction actionWithTitle:@"Gỡ lời đã nhập" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){
            NSMutableDictionary *map=[[NSUserDefaults.standardUserDefaults dictionaryForKey:imports] mutableCopy];[map removeObjectForKey:key];
            [NSUserDefaults.standardUserDefaults setObject:map forKey:imports];weakSelf.key=nil;[weakSelf tick];
        }]];
    }
    if(self.key.length){
        [a addAction:[UIAlertAction actionWithTitle:@"Tìm thủ công" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[weakSelf ask];}]];
    }
    if(self.lines.count){
        for(NSNumber *step in @[@0.5,@-0.5]){
            NSString *name=step.doubleValue>0?@"Lời hiện sớm hơn 0,5 giây":@"Lời hiện muộn hơn 0,5 giây";
            [a addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[weakSelf shift:step.doubleValue];}]];
        }
        [a addAction:[UIAlertAction actionWithTitle:@"Chép toàn bộ lời" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
            NSMutableArray *words=[NSMutableArray array];for(NSArray *item in weakSelf.lines)[words addObject:item[1]];
            UIPasteboard.generalPasteboard.string=[words componentsJoinedByString:@"\n"];
        }]];
        [a addAction:[UIAlertAction actionWithTitle:@"Chia sẻ câu đang hát" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[weakSelf shareLine];}]];
    }
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [presenter(self) presentViewController:a animated:YES completion:nil];
}
-(void)shift:(double)step{
    if(!self.key.length)return;
    NSMutableDictionary *map=[[NSUserDefaults.standardUserDefaults dictionaryForKey:offsets] mutableCopy]?:[NSMutableDictionary dictionary];
    map[self.key]=@(lyricOffset(self.key)+step);
    [NSUserDefaults.standardUserDefaults setObject:map forKey:offsets];[self tick];
}
-(void)shareLine{
    if(self.current<0||self.current>=(NSInteger)self.lines.count){self.status.text=@"Chờ tới câu hát rồi thử lại";return;}
    NSString *line=self.lines[self.current][1];NSDictionary *now=snapshot();
    NSString *credit=[NSString stringWithFormat:@"%@\n%@  ·  ZhinMusic",now[@"song"],now[@"artist"]];
    UIGraphicsImageRendererFormat *format=UIGraphicsImageRendererFormat.defaultFormat;format.scale=1;format.opaque=YES;
    UIImage *image=[[[UIGraphicsImageRenderer alloc]initWithSize:CGSizeMake(1080,1080) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context){
        [ZMP(3) setFill];UIRectFill(CGRectMake(0,0,1080,1080));
        [[Prefs.accent colorWithAlphaComponent:.3] setFill];[[UIBezierPath bezierPathWithOvalInRect:CGRectMake(560,-240,760,760)] fill];
        [line drawInRect:CGRectMake(90,260,900,560) withAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:68 weight:UIFontWeightHeavy],NSForegroundColorAttributeName:UIColor.whiteColor}];
        [credit drawInRect:CGRectMake(90,880,900,140) withAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:34 weight:UIFontWeightMedium],NSForegroundColorAttributeName:ZMColor(0xc6d2dd)}];
    }];
    UIActivityViewController *share=[[UIActivityViewController alloc]initWithActivityItems:@[image] applicationActivities:nil];
    share.popoverPresentationController.sourceView=self;[presenter(self) presentViewController:share animated:YES completion:nil];
}
// Manual search sends only what the person typed, and only when they press Search.
-(void)ask{
    NSDictionary *now=snapshot();
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Tìm thủ công" message:@"Từ khoá bạn nhập sẽ được gửi tới LRCLIB." preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.text=[NSString stringWithFormat:@"%@ %@",now[@"song"],now[@"artist"]];}];
    __weak typeof(self) weakSelf=self;__weak UIAlertController *box=a;
    [a addAction:[UIAlertAction actionWithTitle:@"Tìm" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[weakSelf query:box.textFields.firstObject.text];}]];
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [presenter(self) presentViewController:a animated:YES completion:nil];
}
-(void)query:(NSString *)words{
    words=trim(words);if(!words.length||words.length>300||!self.key.length)return;
    NSURLComponents *c=[NSURLComponents componentsWithString:@"https://lrclib.net/api/search"];
    c.queryItems=@[[NSURLQueryItem queryItemWithName:@"q" value:words]];
    c.percentEncodedQuery=[c.percentEncodedQuery stringByReplacingOccurrencesOfString:@"+" withString:@"%2B"];
    if(!c.URL)return;
    NSMutableURLRequest *req=[NSMutableURLRequest requestWithURL:c.URL];req.timeoutInterval=12;
    [req setValue:@"ZhinMusic v20 (https://github.com/zhengzhin07/ZhinMusic)" forHTTPHeaderField:@"User-Agent"];
    NSString *key=self.key;double length=self.length;self.status.text=@"Đang tìm…";
    __weak typeof(self) weakSelf=self;
    [[NSURLSession.sharedSession dataTaskWithRequest:req completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
        id rows=data.length&&data.length<=4000000?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
        ui(^{[weakSelf choose:rows key:key length:length];});
    }] resume];
}
-(void)choose:(id)rows key:(NSString *)key length:(double)length{
    if(!self.window||![self.key isEqual:key])return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Chọn bản lời" message:nil preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf=self;
    if([rows isKindOfClass:NSArray.class])for(id row in rows){
        if(![row isKindOfClass:NSDictionary.class])continue;
        NSString *lrc=trim(row[@"syncedLyrics"]);
        if(!ZMLines(lrc).count||lrc.length>96000)continue;
        NSNumber *seconds=[row[@"duration"] isKindOfClass:NSNumber.class]?row[@"duration"]:@0;
        NSString *name=[NSString stringWithFormat:@"%@ - %@ (%d:%02d)",trim(row[@"trackName"]),trim(row[@"artistName"]),seconds.intValue/60,seconds.intValue%60];
        [a addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
            NSMutableDictionary *map=[[NSUserDefaults.standardUserDefaults dictionaryForKey:imports] mutableCopy]?:[NSMutableDictionary dictionary];
            map[key]=ZMStoreLyrics(map[key],lrc,length);
            if([[NSPropertyListSerialization dataWithPropertyList:map format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil] length]>1000000){weakSelf.status.text=@"Kho LRC đầy";return;}
            [NSUserDefaults.standardUserDefaults setObject:map forKey:imports];weakSelf.key=nil;[weakSelf tick];
        }]];
        if(a.actions.count==6)break;
    }
    if(!a.actions.count)a.message=@"Không có bản lời có mốc giờ phù hợp.";
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    self.status.text=snapshot()[@"song"];
    [presenter(self) presentViewController:a animated:YES completion:nil];
}
-(void)pick{
    if(!self.key.length){self.status.text=@"Hãy phát một bài trước";return;}
    self.fileKey=self.key;self.fileLength=self.length;
    UIDocumentPickerViewController *p=[[UIDocumentPickerViewController alloc]initForOpeningContentTypes:@[UTTypeData] asCopy:YES];
    p.delegate=self;[presenter(self) presentViewController:p animated:YES completion:nil];
}
-(void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls{
    NSURL *url=urls.firstObject;NSString *key=self.fileKey;double length=self.fileLength;if(!key.length||!url)return;
    __weak typeof(self) weakSelf=self;
    worker(^{
        NSNumber *size=nil;[url getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
        NSString *text=size&&size.unsignedIntegerValue<=96000?[NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:nil]:nil;
        BOOL valid=ZMLines(text).count>0;
        ui(^{
            if(!valid){weakSelf.status.text=@"Cần LRC UTF-8 ≤ 96 KB";return;}
            NSMutableDictionary *map=[[NSUserDefaults.standardUserDefaults dictionaryForKey:imports] mutableCopy]?:[NSMutableDictionary dictionary];
            map[key]=ZMStoreLyrics(map[key],text,length);
            if([[NSPropertyListSerialization dataWithPropertyList:map format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil] length]>1000000){weakSelf.status.text=@"Kho LRC đầy";return;}
            [NSUserDefaults.standardUserDefaults setObject:map forKey:imports];
            weakSelf.key=nil;[weakSelf tick];
        });
    });
}
-(NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return self.lines.count;}
-(void)style:(UITableViewCell *)cell row:(NSInteger)row{
    if(row<0||row>=(NSInteger)self.lines.count)return;
    BOOL active=self.current==row;NSString *word=self.lines[row][1];
    NSString *shown=word.length?word:@"♪";
    NSString *latin=[NSUserDefaults.standardUserDefaults boolForKey:@"ZM20.romanize"]?ZMRomanize(word):nil;
    if(latin)shown=[shown stringByAppendingFormat:@"\n%@",latin];
    cell.textLabel.text=shown;cell.textLabel.numberOfLines=0;
    cell.textLabel.textAlignment=[NSUserDefaults.standardUserDefaults boolForKey:@"ZM20.lyricCenter"]?NSTextAlignmentCenter:NSTextAlignmentNatural;
    CGFloat base=self.isSheet?25:19;
    cell.textLabel.font=[UIFont systemFontOfSize:base+(ZMLyricSize()-1)*4 weight:UIFontWeightBold];
    cell.textLabel.textColor=active?UIColor.whiteColor:[UIColor.whiteColor colorWithAlphaComponent:.56];
    cell.backgroundColor=active?[Prefs.accent colorWithAlphaComponent:.15]:UIColor.clearColor;
    cell.accessibilityIdentifier=active?@"ZM18.active":@"ZM18.line";
}
-(UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath{
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"lyric"]?:[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"lyric"];
    [self style:cell row:indexPath.row];return cell;
}
@end
@interface ZM18Sheet:UIViewController @end
@implementation ZM18Sheet
-(void)viewDidLoad{
    [super viewDidLoad];self.title=@"Lời theo nhạc";self.view.backgroundColor=ZMColor(0x09111b);
    ZM18Words *view=[[ZM18Words alloc]initWithFrame:CGRectZero];view.isSheet=YES;
    view.translatesAutoresizingMaskIntoConstraints=NO;[self.view addSubview:view];
    UILayoutGuide *guide=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[[view.topAnchor constraintEqualToAnchor:guide.topAnchor constant:8],[view.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:10],[view.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-10],[view.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor constant:-12]]];
}
@end
UIViewController *ZMLyricsController(void){[inlineWords hide];return [ZM18Sheet new];}
static __weak UIView *nextFull,*nextMini,*nextScrub,*nextCover,*carousel,*lyricsHost;
static CGRect artwork;
static NSInteger revision=-1;
void ZMPrepareLyrics(void){nextFull=nil;nextMini=nil;nextScrub=nil;nextCover=nil;carousel=nil;}
void ZMLookAt(UIView *v){
    NSString *name=NSStringFromClass(v.class);
    if([name isEqual:@"YTMNowPlayingView"]&&v.bounds.size.height>165)nextFull=v;
    else if(([name isEqual:@"YTMPlayerCarouselView"]||[name isEqual:@"YTMPlayerCarouselCell"])&&v.bounds.size.width>=205&&fabs(v.bounds.size.width-v.bounds.size.height)<=24){
        CGRect r=[v convertRect:v.bounds toView:v.window];
        if(fabs(CGRectGetMidX(r)-CGRectGetMidX(v.window.bounds))<24)carousel=v;
    }
    else if([name isEqual:@"YTMMiniPlayerView"])nextMini=v;
    else if([name isEqual:@"YTMStoryboardScrubber"])nextScrub=v;
    else if(([name isEqual:@"YTImageView"]||[name isEqual:@"YTMMusicThumbnailView"]||[name isEqual:@"YTVideoThumbnailView"])&&v.bounds.size.width>=205&&fabs(v.bounds.size.width-v.bounds.size.height)<7){
        for(UIView *p=v.superview;p;p=p.superview){
            NSString *kind=NSStringFromClass(p.class);
            if([kind isEqual:@"YTMPlayerCarouselCell"]||[kind isEqual:@"YTMPlayerCarouselView"]||[kind isEqual:@"YTMNowPlayingView"]){
                CGRect r=[v convertRect:v.bounds toView:v.window];
                if(CGRectContainsPoint(r,CGPointMake(CGRectGetMidX(v.window.bounds),CGRectGetMidY(r))))nextCover=v;
                break;
            }
        }
    }
}
static void openInline(void){
    if(!full.window||!lyricsHost.window||inlineWords||!cover.window||ZMHasPanel())return;
    inlineWords=[[ZM18Words alloc]initWithFrame:artwork];trigger.hidden=YES;[lyricsHost addSubview:inlineWords];
}
void ZMFinishLyrics(void){
    if(inlineWords&&[presenter(inlineWords) isKindOfClass:UIDocumentPickerViewController.class])return;
    if(inlineWords&&[presenter(inlineWords) isKindOfClass:UIAlertController.class])return;
    // Some versions keep the carousel and the controls in separate branches.
    // Only mount within their shared watch view; never attach to UIWindow.
    if(!nextCover)nextCover=carousel;
    UIView *host=nil;
    if(Prefs.mode!=ZMOriginal&&nextFull&&nextCover&&nextFull.window==nextCover.window){
        for(UIView *p=nextFull;p;p=p.superview){
            BOOL watch=[NSStringFromClass(p.class) isEqual:@"YTMWatchView"];
            if((p==nextFull||watch)&&p.userInteractionEnabled){
                CGRect rect=[nextCover convertRect:nextCover.bounds toView:p];
                if((p==nextFull||[nextCover isDescendantOfView:p])&&CGRectContainsRect(CGRectInset(p.bounds,-1,-1),rect)){
                    host=p;break;
                }
            }
            if(watch)break;
        }
    }
    // A colour or style change restyles the panel; it must not close lyrics the person opened.
    BOOL reopen=inlineWords&&host&&lyricsHost==host&&full==nextFull&&revision!=Prefs.revision;
    if(lyricsHost!=host||full!=nextFull||revision!=Prefs.revision||!host){
        [inlineWords hide];[trigger removeFromSuperview];trigger=nil;revision=Prefs.revision;
    }
    lyricsHost=host;full=nextFull;cover=nextCover;mini=nextMini;scrubber=nextScrub;
    watchController=nil;
    for(UIResponder *q=full?:mini;q;q=q.nextResponder){
        if([NSStringFromClass(q.class) isEqual:@"YTMWatchViewController"]){watchController=(UIViewController *)q;break;}
    }
    if(!host)return;
    CGRect r=[cover convertRect:cover.bounds toView:host];
    if(r.size.width<205||r.size.height<205){
        [inlineWords hide];[trigger removeFromSuperview];trigger=nil;return;
    }
    artwork=r;
    if(!trigger){
        UIAction *action=[UIAction actionWithHandler:^(__kindof UIAction *sender){openInline();}];
        trigger=[UIButton buttonWithType:UIButtonTypeSystem];[trigger addAction:action forControlEvents:UIControlEventTouchUpInside];
        trigger.accessibilityIdentifier=@"ZM18.open";trigger.accessibilityLabel=@"Lời theo nhạc";trigger.tag=18181;
        UIButtonConfiguration *cfg=UIButtonConfiguration.filledButtonConfiguration;
        cfg.cornerStyle=UIButtonConfigurationCornerStyleCapsule;
        cfg.baseBackgroundColor=[ZMColor(0x081219) colorWithAlphaComponent:.76];cfg.baseForegroundColor=UIColor.whiteColor;
        cfg.title=@"Lời";cfg.image=[UIImage systemImageNamed:@"text.quote"];cfg.imagePadding=5;
        cfg.contentInsets=NSDirectionalEdgeInsetsMake(4,7,4,7);
        trigger.configuration=cfg;[host addSubview:trigger];
    }
    trigger.frame=CGRectMake(CGRectGetMaxX(r)-90,CGRectGetMaxY(r)-53,80,44);
    if(reopen&&!inlineWords){inlineWords=[[ZM18Words alloc]initWithFrame:r];trigger.hidden=YES;[host addSubview:inlineWords];}
    if(inlineWords&&!CGRectEqualToRect(inlineWords.frame,r))inlineWords.frame=r;
}
