#import <Foundation/Foundation.h>
#include <cstring>

// IL2CPP copies and frees the string returned by a marshalled C function.
extern "C" char *RunDeck(void) {
    NSMutableDictionary *reply = [NSMutableDictionary dictionary];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"KapiReadDeck" object:reply];
    NSString *deck = reply[@"json"];
    return strdup(deck.UTF8String ?: "");
}
extern "C" void RunEvent(const char *text) {
    if (!text) return;
    NSString *event = [NSString stringWithUTF8String:text];
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:@"KapiGameEvent" object:event];
    });
}
