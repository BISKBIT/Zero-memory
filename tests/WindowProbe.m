#import <UIKit/UIKit.h>
#if !TARGET_OS_SIMULATOR
#error Only for an iOS Simulator test
#endif

static NSURL *reportURL(void) {
    return [[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
}
static UIWindowScene *activeWindowScene(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:UIWindowScene.class] && scene.activationState == UISceneActivationStateForegroundActive)
            return (UIWindowScene *)scene;
    }
    return nil;
}
static void report(NSString *value) {
    NSURL *path = [reportURL() URLByAppendingPathComponent:@"orientation.txt"];
    NSString *old = [NSString stringWithContentsOfURL:path encoding:NSUTF8StringEncoding error:nil] ?: @"";
    [[old stringByAppendingFormat:@"%@\n", value] writeToURL:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
}
static void sample(int index) {
    if (@available(iOS 16.0,*)) {
        UIWindowScene *scene = activeWindowScene();
        UIWindow *window = scene.keyWindow;
        CGRect box = window.bounds;
        UIEdgeInsets safe = window.safeAreaInsets;
        report([NSString stringWithFormat:@"%d %ld %.0f %.0f %.0f %.0f %.0f %.0f", index,(long)scene.interfaceOrientation,box.size.width,box.size.height,safe.left,safe.top,safe.right,safe.bottom]);
        if (index >= 3) return;
        UIInterfaceOrientationMask mask = index == 1 ? UIInterfaceOrientationMaskLandscapeRight : UIInterfaceOrientationMaskLandscapeLeft;
        UIWindowSceneGeometryPreferencesIOS *preferences = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:mask];
        [scene requestGeometryUpdateWithPreferences:preferences errorHandler:^(NSError *err) { report(err.localizedDescription); }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,20*NSEC_PER_SEC),dispatch_get_main_queue(),^{sample(index+1);});
    }
}
__attribute__((constructor)) static void start_probe(void) {
    if (!getenv("ZERO_TEST_PROBE")) return;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,35*NSEC_PER_SEC),dispatch_get_main_queue(),^{sample(0);});
}
