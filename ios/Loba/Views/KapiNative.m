#import <UIKit/UIKit.h>
#import <crt_externs.h>

// Keep regular builds independent of the optional Unity device export.
@protocol KapiPlayer <NSObject>
+ (instancetype)getInstance;
- (void)runEmbeddedWithArgc:(int)argc argv:(char **)argv appLaunchOpts:(NSDictionary *)options;
- (id<UIApplicationDelegate>)appController;
- (void)registerFrameworkListener:(id)listener;
- (void)unloadApplication;
@end

@interface KapiNative : NSObject
@property(nonatomic,strong) id<KapiPlayer> player;
@property(nonatomic,weak) UIWindow *host;
@property(nonatomic,strong) UIWindow *cover;
@property(nonatomic,copy) NSString *deck;
@property(nonatomic) BOOL unloading;
@end

@implementation KapiNative
+ (void)load {
    static KapiNative *bridge;
    bridge = [KapiNative new];
    NSNotificationCenter *bus = NSNotificationCenter.defaultCenter;
    [bus addObserver:bridge selector:@selector(start:) name:@"KapiStart" object:nil];
    [bus addObserver:bridge selector:@selector(frameReady:) name:@"KapiGameEvent" object:nil];
    [bus addObserver:bridge selector:@selector(read:) name:@"KapiReadDeck" object:nil];
    [bus addObserver:bridge selector:@selector(stop:) name:@"KapiStop" object:nil];
    for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidBecomeActiveNotification,
                             UIApplicationWillEnterForegroundNotification, UIApplicationDidEnterBackgroundNotification])
        [bus addObserver:bridge selector:@selector(lifecycle:) name:name object:nil];
}
- (void)start:(NSNotification *)note {
    NSMutableDictionary *request = note.object;
    if (self.deck || self.unloading || !request[@"window"] || !request[@"json"]) return;
    if (!self.player) {
        NSString *path = [NSBundle.mainBundle.privateFrameworksPath stringByAppendingPathComponent:@"UnityFramework.framework"];
        NSBundle *bundle = [NSBundle bundleWithPath:path];
        if (![bundle load]) return;
        Class<KapiPlayer> type = NSClassFromString(@"UnityFramework");
        self.player = [type getInstance];
        if (!self.player) return;
        [self.player registerFrameworkListener:self];
    }
    self.host = request[@"window"];
    self.deck = request[@"json"];
    // Unity makes its own window key during bootstrap. Hold the exact SwiftUI
    // frame above both windows without stealing key-window ownership.
    UIWindow *host = self.host;
    if (host.windowScene) {
        UIView *still = [host snapshotViewAfterScreenUpdates:NO];
        if (still) {
            UIWindow *cover = [[UIWindow alloc] initWithWindowScene:host.windowScene];
            cover.frame = host.frame;
            cover.windowLevel = host.windowLevel + 1;
            cover.rootViewController = [UIViewController new];
            still.frame = cover.bounds;
            still.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [cover.rootViewController.view addSubview:still];
            self.cover = cover;
            cover.hidden = NO;
        }
    }
    [self.player runEmbeddedWithArgc:*_NSGetArgc() argv:*_NSGetArgv() appLaunchOpts:nil];
    request[@"launched"] = @YES;
}
- (void)frameReady:(NSNotification *)note {
    if (![note.object isEqual:@"ready"] || !self.cover || !self.deck) return;
    UIWindow *cover = self.cover;
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled() ? 0.12 : 0.42
                          delay:0 options:UIViewAnimationOptionCurveEaseInOut
                     animations:^{ cover.alpha = 0; }
                     completion:^(BOOL finished) {
        cover.hidden = YES;
        if (self.cover == cover) self.cover = nil;
    }];
}
- (void)read:(NSNotification *)note {
    if (self.deck) [(NSMutableDictionary *)note.object setObject:self.deck forKey:@"json"];
}
- (void)stop:(NSNotification *)note {
    if (!self.deck) return;
    self.cover.hidden = YES;
    self.cover = nil;
    self.deck = nil;
    self.unloading = YES;
    [self.player unloadApplication];
    [self restore];
}
- (void)restore {
    self.player.appController.window.hidden = YES;
    [self.host makeKeyAndVisible];
}
- (void)unityDidUnload:(NSNotification *)note {
    [self restore];
    self.unloading = NO;
    self.host = nil;
}
- (void)lifecycle:(NSNotification *)note {
    if (!self.deck) return;
    UIApplication *app = UIApplication.sharedApplication;
    id<UIApplicationDelegate> controller = self.player.appController;
    if ([note.name isEqual:UIApplicationWillResignActiveNotification]) [controller applicationWillResignActive:app];
    if ([note.name isEqual:UIApplicationDidBecomeActiveNotification]) [controller applicationDidBecomeActive:app];
    if ([note.name isEqual:UIApplicationWillEnterForegroundNotification]) [controller applicationWillEnterForeground:app];
    if ([note.name isEqual:UIApplicationDidEnterBackgroundNotification]) [controller applicationDidEnterBackground:app];
}
@end
