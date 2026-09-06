#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>
#include "sony_head_tracker/control.hpp"
#include <arpa/inet.h>
#include <sys/socket.h>
#include <unistd.h>

@interface Companion : NSObject <NSApplicationDelegate> {
    NSStatusItem *_status;
    NSMenuItem *_message;
    NSMenu *_choices;
    EventHotKeyRef _hotKey;
    EventHandlerRef _handler;
}
- (void)recenter:(id)sender;
@end

static OSStatus hotKeyHandler(EventHandlerCallRef, EventRef event, void *context) {
    EventHotKeyID identifier{};
    if (GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID,
                          nullptr, sizeof(identifier), nullptr, &identifier) != noErr ||
        identifier.signature != 'SECR' || identifier.id != 1) return eventNotHandledErr;
    [(__bridge Companion *)context recenter:nil];
    return noErr;
}

@implementation Companion
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;
    _status = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    _status.button.title = @"ETS2";
    NSMenu *menu = [NSMenu new];
    _message = [[NSMenuItem alloc] initWithTitle:@"ETS2 view recenter" action:nil keyEquivalent:@""];
    [menu addItem:_message];
    NSMenuItem *recenter = [[NSMenuItem alloc] initWithTitle:@"Recenter now" action:@selector(recenter:) keyEquivalent:@""];
    recenter.target = self;
    [menu addItem:recenter];
    NSMenuItem *shortcut = [[NSMenuItem alloc] initWithTitle:@"Global shortcut" action:nil keyEquivalent:@""];
    _choices = [NSMenu new];
    NSArray<NSString *> *titles = @[@"⌃⌥R", @"⌃⇧R", @"⌘⇧R", @"⌃⌥C", @"Off"];
    for (NSInteger index = 0; index < static_cast<NSInteger>(titles.count); ++index) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:titles[index] action:@selector(selectShortcut:) keyEquivalent:@""];
        item.tag = index;
        item.target = self;
        [_choices addItem:item];
    }
    shortcut.submenu = _choices;
    [menu addItem:shortcut];
    [menu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"Quit ETS2 Companion" action:@selector(terminate:) keyEquivalent:@"q"];
    quit.target = NSApp;
    [menu addItem:quit];
    _status.menu = menu;
    EventTypeSpec type{kEventClassKeyboard, kEventHotKeyPressed};
    if (InstallEventHandler(GetApplicationEventTarget(), hotKeyHandler, 1, &type,
                            (__bridge void *)self, &_handler) != noErr) {
        _message.title = @"Shortcut handler unavailable";
        return;
    }
    NSInteger selected = [[NSUserDefaults standardUserDefaults] integerForKey:@"shortcut"];
    if (selected < 0 || selected > 4) selected = 0;
    [self applyShortcut:selected];
}
- (void)applyShortcut:(NSInteger)index {
    const UInt32 keys[] = {kVK_ANSI_R, kVK_ANSI_R, kVK_ANSI_R, kVK_ANSI_C};
    const UInt32 modifiers[] = {controlKey | optionKey, controlKey | shiftKey,
                               cmdKey | shiftKey, controlKey | optionKey};
    if (_hotKey) { UnregisterEventHotKey(_hotKey); _hotKey = nullptr; }
    for (NSMenuItem *item in _choices.itemArray) item.state = NSControlStateValueOff;
    if (index != 4 && RegisterEventHotKey(keys[index], modifiers[index], {'SECR', 1},
            GetApplicationEventTarget(), 0, &_hotKey) != noErr) {
        _message.title = @"Shortcut unavailable; choose another";
        NSBeep();
        return;
    }
    [_choices itemAtIndex:index].state = NSControlStateValueOn;
    [[NSUserDefaults standardUserDefaults] setInteger:index forKey:@"shortcut"];
    _message.title = index == 4 ? @"Global shortcut off" : @"Global shortcut ready";
}
- (void)selectShortcut:(NSMenuItem *)sender { [self applyShortcut:sender.tag]; }
- (void)recenter:(id)sender {
    (void)sender;
    const int fd = socket(AF_INET, SOCK_DGRAM, 0);
    sockaddr_in destination{};
    destination.sin_family = AF_INET;
    destination.sin_port = htons(sony::kControlPort);
    destination.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    const auto size = sendto(fd, sony::kRecenterCommand.data(), sony::kRecenterCommand.size(), 0,
                            reinterpret_cast<const sockaddr *>(&destination), sizeof(destination));
    if (fd >= 0) close(fd);
    // UDP send success does not prove that the game is running or received it.
    _message.title = size == static_cast<ssize_t>(sony::kRecenterCommand.size())
        ? @"Recenter sent — ETS2 must be running" : @"Unable to send recenter";
}
- (void)applicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    if (_hotKey) UnregisterEventHotKey(_hotKey);
    if (_handler) RemoveEventHandler(_handler);
}
@end

int main() {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        Companion *delegate = [Companion new];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
