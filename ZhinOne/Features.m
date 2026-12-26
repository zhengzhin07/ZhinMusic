#import "ZM.h"
#import <MediaPlayer/MediaPlayer.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Everything here stays on the device. Nothing touches the audio path, ads or the account.
static NSString *const historyKey=@"ZM20.history";
static NSString *const favoriteKey=@"ZM20.favorites";
static NSString *const autoColorKey=@"ZM20.autoColor";

static NSUserDefaults *store(void){return NSUserDefaults.standardUserDefaults;}
static BOOL text(id v){return [v isKindOfClass:NSString.class]&&[v length]>0&&[v length]<=300;}
static NSArray *clean(id list){
    NSMutableArray *out=[NSMutableArray array];
    if([list isKindOfClass:NSArray.class])for(id row in list){
        if(![row isKindOfClass:NSDictionary.class]||!text(row[@"song"])||![row[@"artist"] isKindOfClass:NSString.class])continue;
        [out addObject:row];
    }
    return out;
}
static double num(NSDictionary *d,NSString *k){
    id n=d[k];return [n isKindOfClass:NSNumber.class]&&isfinite([n doubleValue])?[n doubleValue]:0;
}
static NSUInteger find(NSArray *list,NSString *song,NSString *artist){
    for(NSUInteger i=0;i<list.count;i++)if([list[i][@"song"] isEqual:song]&&[list[i][@"artist"] isEqual:artist])return i;
    return NSNotFound;
}
NSArray *ZMHistory(void){return clean([store() arrayForKey:historyKey]);}
NSArray *ZMFavorites(void){return clean([store() arrayForKey:favoriteKey]);}
NSArray *ZMHistoryAdd(NSArray *history,NSString *song,NSString *artist,double seconds,BOOL newPlay,double when){
    NSMutableArray *out=[clean(history) mutableCopy];
    if(!text(song)||!artist)return out;
    NSUInteger i=find(out,song,artist);
    NSDictionary *old=i==NSNotFound?nil:out[i];
    if(old)[out removeObjectAtIndex:i];
    [out insertObject:@{@"song":song,@"artist":artist,@"last":@(when),
        @"plays":@(num(old,@"plays")+(newPlay?1:0)),@"seconds":@(num(old,@"seconds")+MAX(0,seconds))} atIndex:0];
    while(out.count>300)[out removeLastObject];
    return out;
}
BOOL ZMIsFavorite(NSString *song,NSString *artist){return find(ZMFavorites(),song,artist)!=NSNotFound;}
BOOL ZMToggleFavorite(NSString *song,NSString *artist){
    if(!text(song)||!artist)return NO;
    NSMutableArray *all=[ZMFavorites() mutableCopy];NSUInteger i=find(all,song,artist);
    if(i==NSNotFound)[all insertObject:@{@"song":song,@"artist":artist} atIndex:0];else [all removeObjectAtIndex:i];
    while(all.count>500)[all removeLastObject];
    [store() setObject:all forKey:favoriteKey];return i==NSNotFound;
}

#pragma mark - Player state

static double playbackRate(void){
    id n=MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate];
    return [n isKindOfClass:NSNumber.class]?[n doubleValue]:0;
}
static BOOL shown(UIView *v){
    for(UIView *p=v;p;p=p.superview)if(p.hidden||p.alpha<.01)return NO;
    return v.window!=nil;
}
static UIControl *playControl(UIView *v,BOOL inMini,int depth){
    if(depth>40)return nil;
    NSString *name=NSStringFromClass(v.class);
    inMini=inMini||[name isEqual:@"YTMMiniPlayerView"];
    if([v isKindOfClass:UIControl.class]&&shown(v)&&([name isEqual:@"YTMPlayButton"]||(inMini&&[name isEqual:@"MDCFloatingButton"])))return (UIControl *)v;
    for(UIView *c in v.subviews){UIControl *found=playControl(c,inMini,depth+1);if(found)return found;}
    return nil;
}
static BOOL pausePlayer(void){
    if(playbackRate()<=0)return NO;
    for(UIScene *scene in UIApplication.sharedApplication.connectedScenes){
        if(![scene isKindOfClass:UIWindowScene.class])continue;
        for(UIWindow *w in ((UIWindowScene *)scene).windows){
            UIControl *c=playControl(w,NO,0);
            if(c){[c sendActionsForControlEvents:UIControlEventTouchUpInside];return YES;}
        }
    }
    return NO;
}
static void notice(NSString *title,NSString *message){
    for(UIScene *scene in UIApplication.sharedApplication.connectedScenes){
        if(![scene isKindOfClass:UIWindowScene.class])continue;
        for(UIWindow *w in ((UIWindowScene *)scene).windows){
            if(!w.isKeyWindow)continue;
            UIViewController *host=w.rootViewController;
            while(host.presentedViewController)host=host.presentedViewController;
            UIAlertController *a=[UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
            [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
            [host presentViewController:a animated:YES completion:nil];return;
        }
    }
}

#pragma mark - Sleep timer

static NSDate *deadline;
static NSString *stopAfter;
static NSTimer *sleeper;
static NSString *currentKey(void){return ZMNowPlaying()[@"key"];}
NSString *ZMSleepStatus(void){
    if(stopAfter)return @"Hết bài này";
    if(!deadline)return @"Đang tắt";
    return [NSString stringWithFormat:@"Còn %.0f phút",ceil(MAX(0,deadline.timeIntervalSinceNow)/60)];
}
static void fire(void){
    [sleeper invalidate];sleeper=nil;deadline=nil;stopAfter=nil;
    if(playbackRate()<=0)return;
    BOOL tapped=pausePlayer();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        if(!tapped||playbackRate()>0)notice(@"Hẹn giờ ngủ",@"Đã hết giờ nhưng chưa tự dừng được. Hãy bấm tạm dừng.");
    });
}
// minutes: 0 turns the timer off, -1 stops when the current song ends.
void ZMSleep(NSInteger minutes){
    [sleeper invalidate];sleeper=nil;deadline=nil;stopAfter=nil;
    if(minutes==0)return;
    if(minutes<0){NSString *key=currentKey();if(!key.length)return;stopAfter=key;}
    else deadline=[NSDate dateWithTimeIntervalSinceNow:minutes*60];
    sleeper=[NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *t){
        if(deadline&&deadline.timeIntervalSinceNow<=0){fire();return;}
        if(stopAfter){
            NSDictionary *now=ZMNowPlaying();
            double time=[now[@"time"] doubleValue],length=[now[@"length"] doubleValue];
            if(![now[@"key"] isEqual:stopAfter]||(length>0&&time>=0&&length-time<=1.5))fire();
        }
    }];
}

#pragma mark - Colour from artwork

BOOL ZMAutoColor(void){return [store() boolForKey:autoColorKey];}
UIColor *ZMArtColor(UIImage *image){
    if(!image.CGImage)return nil;
    unsigned char px[4]={0};
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGContextRef c=CGBitmapContextCreate(px,1,1,8,4,space,(CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if(!c)return nil;
    CGContextSetInterpolationQuality(c,kCGInterpolationMedium);
    CGContextDrawImage(c,CGRectMake(0,0,1,1),image.CGImage);CGContextRelease(c);
    UIColor *average=[UIColor colorWithRed:px[0]/255. green:px[1]/255. blue:px[2]/255. alpha:1];
    CGFloat h=0,s=0,v=0,a=0;
    if(![average getHue:&h saturation:&s brightness:&v alpha:&a])return average;
    return [UIColor colorWithHue:h saturation:s<.08?s:MAX(.45,MIN(.8,s*1.5)) brightness:MAX(.85,v) alpha:1];
}
static NSString *colored;
static void followArtwork(NSString *key){
    if(!ZMAutoColor()||Prefs.mode==ZMOriginal||[colored isEqual:key])return;
    MPMediaItemArtwork *art=MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo[MPMediaItemPropertyArtwork];
    if(![art isKindOfClass:MPMediaItemArtwork.class])return;
    UIColor *color=ZMArtColor([art imageWithSize:CGSizeMake(64,64)]);
    if(!color)return;
    colored=[key copy];Prefs.custom=color;[Prefs save];ZMRefresh();
}
void ZMSetAutoColor(BOOL on){
    [store() setBool:on forKey:autoColorKey];colored=nil;
    if(on){NSString *key=currentKey();if(key.length)followArtwork(key);}
    else {Prefs.custom=nil;[Prefs save];ZMRefresh();}
}

#pragma mark - Listening history

void ZMStartFeatures(void){
    static NSTimer *tracker;if(tracker)return;
    __block NSString *last=nil;__block double heard=0;__block BOOL counted=NO;
    tracker=[NSTimer scheduledTimerWithTimeInterval:5 repeats:YES block:^(NSTimer *t){
        if(playbackRate()<=0)return;
        NSDictionary *now=ZMNowPlaying();NSString *key=now[@"key"];
        if(!key.length)return;
        if(![key isEqual:last]){last=[key copy];heard=0;counted=NO;}
        followArtwork(key);
        heard+=5;
        BOOL play=!counted&&heard>=30;if(play)counted=YES;
        [store() setObject:ZMHistoryAdd(ZMHistory(),now[@"song"],now[@"artist"],5,play,NSDate.date.timeIntervalSince1970) forKey:historyKey];
    }];
    tracker.tolerance=1;
}

#pragma mark - Backup

static NSArray *backupKeys(void){
    NSMutableArray *keys=[@[Domain,@"ZM18.imports",historyKey,favoriteKey,autoColorKey,@"ZM20.offsets",@"ZM20.lyricSize",@"ZM20.lyricCenter",@"ZM20.romanize"] mutableCopy];
    for(int i=1;i<4;i++)[keys addObject:[Domain stringByAppendingFormat:@".profile.%d",i]];
    return keys;
}
NSData *ZMBackup(void){
    NSMutableDictionary *values=[NSMutableDictionary dictionary];
    for(NSString *key in backupKeys()){id v=[store() objectForKey:key];if(v)values[key]=v;}
    NSDictionary *root=@{@"zhinmusic":@1,@"values":values};
    return [NSJSONSerialization isValidJSONObject:root]?[NSJSONSerialization dataWithJSONObject:root options:NSJSONWritingPrettyPrinted error:nil]:nil;
}
// Only known keys with the expected type are written back. Online lookup consent is never imported.
BOOL ZMRestore(NSData *data){
    if(!data.length||data.length>3000000)return NO;
    id root=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if(![root isKindOfClass:NSDictionary.class]||![root[@"zhinmusic"] isEqual:@1]||![root[@"values"] isKindOfClass:NSDictionary.class])return NO;
    NSDictionary *values=root[@"values"];
    for(NSString *key in backupKeys()){
        id v=values[key];Class want=NSDictionary.class;
        if([key isEqual:historyKey]||[key isEqual:favoriteKey])want=NSArray.class;
        if([key isEqual:autoColorKey]||[key isEqual:@"ZM20.lyricSize"]||[key isEqual:@"ZM20.lyricCenter"]||[key isEqual:@"ZM20.romanize"])want=NSNumber.class;
        if([v isKindOfClass:want])[store() setObject:v forKey:key];
    }
    [Prefs restore];Prefs.revision++;ZMRequest();return YES;
}

#pragma mark - Pages

static NSString *duration(double s){
    long m=(long)(s/60);
    return m<60?[NSString stringWithFormat:@"%ld phút",m]:[NSString stringWithFormat:@"%ld giờ %ld phút",m/60,m%60];
}
// A small table: each section is @[title, rows], each row is @[title, detail, block or NSNull].
@interface ZM20List:UITableViewController
@property(nonatomic,copy) NSArray *(^build)(ZM20List *list);
@property(nonatomic,strong) NSArray *sections;
- (void)reload;
@end
@implementation ZM20List
- (void)viewDidLoad{[super viewDidLoad];[self reload];}
- (void)viewWillAppear:(BOOL)animated{[super viewWillAppear:animated];[self reload];}
- (void)reload{self.sections=self.build?self.build(self):@[];[self.tableView reloadData];}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t{return self.sections.count;}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s{return [self.sections[s][1] count];}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s{return self.sections[s][0];}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p{
    UITableViewCell *cell=[t dequeueReusableCellWithIdentifier:@"row"]?:[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"row"];
    NSArray *row=self.sections[p.section][1][p.row];
    cell.textLabel.text=row[0];cell.textLabel.numberOfLines=2;
    cell.detailTextLabel.text=row[1];cell.detailTextLabel.textColor=UIColor.secondaryLabelColor;
    return cell;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p{
    [t deselectRowAtIndexPath:p animated:YES];
    id action=self.sections[p.section][1][p.row][2];
    if(action!=NSNull.null){((dispatch_block_t)action)();[self reload];}
}
@end
static ZM20List *list(NSString *title,NSArray *(^build)(ZM20List *)){
    ZM20List *l=[[ZM20List alloc]initWithStyle:UITableViewStyleInsetGrouped];l.title=title;l.build=build;
    l.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;return l;
}
// Tapping a song copies its name so it can be pasted into the player's own search.
static NSArray *songRow(NSDictionary *d,NSString *detail){
    NSString *name=[d[@"artist"] length]?[NSString stringWithFormat:@"%@ - %@",d[@"song"],d[@"artist"]]:d[@"song"];
    return @[name,detail,[^{UIPasteboard.generalPasteboard.string=name;notice(@"Đã chép tên bài",name);} copy]];
}
@interface ZM20Backup:NSObject<UIDocumentPickerDelegate>
@end
@implementation ZM20Backup
- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls{
    NSNumber *size=nil;[urls.firstObject getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
    NSData *data=size&&size.unsignedIntegerValue<=3000000?[NSData dataWithContentsOfURL:urls.firstObject]:nil;
    BOOL ok=ZMRestore(data);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{
        notice(ok?@"Đã khôi phục":@"Không đọc được tệp",ok?@"Cài đặt và dữ liệu ZhinMusic đã được nạp lại.":@"Hãy chọn tệp sao lưu do ZhinMusic tạo.");
    });
}
@end
UIViewController *ZMFeaturePage(NSInteger tag){
    if(tag==40)return list(@"Hẹn giờ ngủ",^NSArray *(ZM20List *l){
        NSMutableArray *rows=[NSMutableArray array];
        for(NSNumber *m in @[@15,@30,@45,@60,@90,@-1,@0]){
            NSInteger minutes=m.integerValue;
            NSString *name=minutes>0?[NSString stringWithFormat:@"%ld phút",(long)minutes]:minutes<0?@"Khi hết bài đang phát":@"Tắt hẹn giờ";
            [rows addObject:@[name,@"",[^{ZMSleep(minutes);} copy]]];
        }
        return @[@[ZMSleepStatus(),rows]];
    });
    if(tag==41)return list(@"Lịch sử nghe",^NSArray *(ZM20List *l){
        NSMutableArray *rows=[NSMutableArray array];
        NSDateFormatter *f=[NSDateFormatter new];f.dateFormat=@"HH:mm  dd/MM";
        for(NSDictionary *d in ZMHistory())[rows addObject:songRow(d,[f stringFromDate:[NSDate dateWithTimeIntervalSince1970:num(d,@"last")]])];
        if(!rows.count)return @[@[@"Chưa có bài nào. Lịch sử được ghi từ lúc cài bản này.",@[]]];
        return @[@[@"Chạm để chép tên bài",rows],@[@"",@[@[@"Xoá lịch sử và thống kê",@"",[^{[store() removeObjectForKey:historyKey];} copy]]]]];
    });
    if(tag==42)return list(@"Thống kê",^NSArray *(ZM20List *l){
        NSArray *all=ZMHistory();double total=0,plays=0;
        NSMutableDictionary<NSString *,NSNumber *> *artists=[NSMutableDictionary dictionary];
        for(NSDictionary *d in all){
            total+=num(d,@"seconds");plays+=num(d,@"plays");
            if([d[@"artist"] length])artists[d[@"artist"]]=@(artists[d[@"artist"]].doubleValue+num(d,@"seconds"));
        }
        NSArray *top=[all sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){return [@(num(b,@"plays")) compare:@(num(a,@"plays"))];}];
        NSMutableArray *songs=[NSMutableArray array],*people=[NSMutableArray array];
        for(NSDictionary *d in top){if(songs.count==10)break;[songs addObject:songRow(d,[NSString stringWithFormat:@"%.0f lượt",num(d,@"plays")])];}
        for(NSString *name in [artists keysSortedByValueUsingComparator:^NSComparisonResult(NSNumber *a,NSNumber *b){return [b compare:a];}]){
            if(people.count==10)break;[people addObject:@[name,duration(artists[name].doubleValue),NSNull.null]];
        }
        return @[@[@"Tổng quan",@[@[@"Thời gian nghe",duration(total),NSNull.null],@[@"Lượt nghe",[NSString stringWithFormat:@"%.0f",plays],NSNull.null]]],@[@"Bài nghe nhiều",songs],@[@"Nghệ sĩ nghe nhiều",people]];
    });
    if(tag==43)return list(@"Yêu thích",^NSArray *(ZM20List *l){
        NSMutableArray *rows=[NSMutableArray array];
        for(NSDictionary *d in ZMFavorites())[rows addObject:songRow(d,@"Chạm để chép tên bài")];
        NSDictionary *now=ZMNowPlaying();NSString *song=now[@"song"],*artist=now[@"artist"];
        NSMutableArray *sections=[NSMutableArray array];
        if(song.length)[sections addObject:@[@"Đang phát",@[@[ZMIsFavorite(song,artist)?@"Bỏ yêu thích bài này":@"Thêm bài này",song,[^{ZMToggleFavorite(song,artist);} copy]]]]];
        [sections addObject:@[rows.count?@"Đã lưu trên máy":@"Chưa lưu bài nào",rows]];
        return sections;
    });
    if(tag==45){
        static ZM20Backup *picker;if(!picker)picker=[ZM20Backup new];
        return list(@"Sao lưu",^NSArray *(ZM20List *l){
            __weak ZM20List *weak=l;
            dispatch_block_t save=^{
                NSData *data=ZMBackup();
                NSURL *url=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"ZhinMusic-backup.json"]];
                if(![data writeToURL:url atomically:YES])return;
                UIActivityViewController *share=[[UIActivityViewController alloc]initWithActivityItems:@[url] applicationActivities:nil];
                share.popoverPresentationController.sourceView=weak.view;[weak presentViewController:share animated:YES completion:nil];
            };
            dispatch_block_t load=^{
                UIDocumentPickerViewController *p=[[UIDocumentPickerViewController alloc]initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES];
                p.delegate=picker;[weak presentViewController:p animated:YES completion:nil];
            };
            return @[@[@"Cài đặt, lời đã nhập, lịch sử và yêu thích",@[@[@"Xuất tệp sao lưu",@"",[save copy]],@[@"Khôi phục từ tệp",@"",[load copy]]]]];
        });
    }
    return nil;
}
