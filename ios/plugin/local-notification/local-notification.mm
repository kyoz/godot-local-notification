//
//  local-notification.m
//  local-notification
//
//  Created by Kyoz on 14/07/2023.
//

#import <Foundation/Foundation.h>
#import <UserNotifications/UserNotifications.h>
#import <UIKit/UIKit.h>

#include <atomic>

#ifdef VERSION_4_0
#include "core/object/class_db.h"
#else
#include "core/class_db.h"
#endif

#include "local-notification.h"

LocalNotification *LocalNotification::instance = NULL;

// iOS returns the permission status later, on a background thread. So it must not be
// a member of the plugin, which can be freed before iOS calls back.
static std::atomic<bool> granted(false);
static id foreground_observer = nil;

static void refresh_permission_status() {
    [UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        granted = settings.authorizationStatus == UNAuthorizationStatusAuthorized;
    }];
}

static NSString *to_ns_string(const String &text) {
    NSString *result = [NSString stringWithUTF8String:text.utf8().get_data()];
    return result != nil ? result : @"";
}

LocalNotification::LocalNotification() {
    instance = this;

    // Know the status before the game asks for it, and update it when
    // the player comes back from the app settings
    refresh_permission_status();
    foreground_observer = [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:nil usingBlock:^(NSNotification *notification) {
        refresh_permission_status();
    }];
    NSLog(@"initialize local_notification");
}

LocalNotification::~LocalNotification() {
    if (instance == this) {
        instance = NULL;
    }

    if (foreground_observer != nil) {
        [[NSNotificationCenter defaultCenter] removeObserver:foreground_observer];
        foreground_observer = nil;
    }

    NSLog(@"deinitialize local_notification");
}

LocalNotification *LocalNotification::get_singleton() {
    return instance;
};


void LocalNotification::_bind_methods() {
    ADD_SIGNAL(MethodInfo("permission_request_completed"));
    
    ClassDB::bind_method("isPermissionGranted", &LocalNotification::isPermissionGranted);
    ClassDB::bind_method("requestPermission", &LocalNotification::requestPermission);
    ClassDB::bind_method("openAppSetting", &LocalNotification::openAppSetting);
    ClassDB::bind_method("show", &LocalNotification::show);
    ClassDB::bind_method("showRepeating", &LocalNotification::showRepeating);
    ClassDB::bind_method("showDaily", &LocalNotification::showDaily);
    ClassDB::bind_method("cancel", &LocalNotification::cancel);
}


bool LocalNotification::isPermissionGranted() {
    NSLog(@"[GodotLocalNotification] called isPermissionGranted()");

    refresh_permission_status();

    return granted;
}

void LocalNotification::requestPermission() {
    NSLog(@"[GodotLocalNotification] called requestPermission()");

    [UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:UNAuthorizationOptionBadge | UNAuthorizationOptionSound | UNAuthorizationOptionAlert completionHandler:^(BOOL is_granted, NSError * _Nullable error) {
        if (error) {
            NSLog(@"[GodotLocalNotification] request permission error: %@", error);
        }

        granted = is_granted;

        [UNUserNotificationCenter.currentNotificationCenter removeAllDeliveredNotifications];

        dispatch_async(dispatch_get_main_queue(), ^{
            LocalNotification *plugin = LocalNotification::get_singleton();
            if (plugin) {
                plugin->emit_signal("permission_request_completed");
            }
        });
    }];
}

void LocalNotification::openAppSetting() {
    [[UIApplication sharedApplication]
                openURL:[NSURL URLWithString:UIApplicationOpenSettingsURLString]
                options:[[NSDictionary alloc] init]
                completionHandler:^(BOOL success) {
               }];
}

void LocalNotification::show(const String &title, const String &message, const int &interval, const int &tag) {
    if(!granted) {
        NSLog(@"[GodotLocalNotification] No permission granted");
        return;
    }
    
    // iOS crashes the app if it's not greater than 0
    if (interval <= 0) {
        NSLog(@"[GodotLocalNotification] interval must be greater than 0");
        return;
    }

    NSString *_title = to_ns_string(title);
    NSString *_message = to_ns_string(message);
    NSString *_identifier = [NSString stringWithFormat:@"ln_%d", tag];
    NSLog(@"[GodotLocalNotification] show(%@, %@, %@, %@)", _title, _message, @(interval), @(tag));
    
    if (@available(iOS 10.0, *)) {
        [UNUserNotificationCenter.currentNotificationCenter removePendingNotificationRequestsWithIdentifiers:@[_identifier]];
        UNMutableNotificationContent *content = [UNMutableNotificationContent new];
        content.title = _title;
        content.body = _message;
        content.sound = [UNNotificationSound defaultSound];
        
        //content.categoryIdentifier = @"Call menu";
        UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:interval repeats:NO];
        UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:_identifier content:content trigger:trigger];
        [UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:request withCompletionHandler:^(NSError * _Nullable error) {
            if (error) {
                NSLog(@"[GodotLocalNotification] Error when add notification request: %@", error);
            }
        }];
    } else {
        NSLog(@"[GodotLocalNotification] Unsupport");
    }
}

void LocalNotification::showRepeating(const String &title, const String &message, const int &interval, const int &repeat_interval, const int &tag) {
    if(!granted) {
        NSLog(@"[GodotLocalNotification] No permission granted");
        return;
    }
    
    NSString *_title = to_ns_string(title);
    NSString *_message = to_ns_string(message);
    NSString *_identifier = [NSString stringWithFormat:@"ln_%d", tag];
    NSLog(@"[GodotLocalNotification] showRepeating(%@, %@, %@, %@, %@)", _title, _message, @(repeat_interval), @(interval), @(tag));

    if (@available(iOS 10.0, *)) {
        [UNUserNotificationCenter.currentNotificationCenter removePendingNotificationRequestsWithIdentifiers:@[_identifier]];
        UNMutableNotificationContent *content = [UNMutableNotificationContent new];
        content.title = _title;
        content.body = _message;
        content.sound = [UNNotificationSound defaultSound];
        
        int _repeat_interval = repeat_interval;
        
        // Must be at least 60 seconds
        if (_repeat_interval < 60) {
            _repeat_interval = 60;
        }
        
        UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:_repeat_interval repeats:YES];
        UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:_identifier content:content trigger:trigger];
        [UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:request withCompletionHandler:^(NSError * _Nullable error) {
            if (error) {
                NSLog(@"[GodotLocalNotification] Error when add notification request: %@", error);
            }
        }];
    } else {
        NSLog(@"[GodotLocalNotification] Unsupport");
    }
}

void LocalNotification::showDaily(const String &title, const String &message, const int &at_hour, const int &at_minute, const int &tag) {
    if(!granted) {
        NSLog(@"[GodotLocalNotification] No permission granted");
        return;
    }
    
    NSString *_title = to_ns_string(title);
    NSString *_message = to_ns_string(message);
    NSString *_identifier = [NSString stringWithFormat:@"ln_%d", tag];
    NSLog(@"[GodotLocalNotification] showDaily(%@, %@, %@, %@)", _title, _message, @(at_hour), @(at_minute));
    
    if (@available(iOS 10.0, *)) {
        [UNUserNotificationCenter.currentNotificationCenter removePendingNotificationRequestsWithIdentifiers:@[_identifier]];
        UNMutableNotificationContent *content = [UNMutableNotificationContent new];
        content.title = _title;
        content.body = _message;
        content.sound = [UNNotificationSound defaultSound];
        
        NSDateComponents* date = [[NSDateComponents alloc] init];
        date.hour = at_hour;
        date.minute = at_minute;
        
        UNCalendarNotificationTrigger* trigger = [UNCalendarNotificationTrigger triggerWithDateMatchingComponents:date repeats:YES];
        UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:_identifier content:content trigger:trigger];
        [UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:request withCompletionHandler:^(NSError * _Nullable error) {
            if(error) NSLog(@"Error when schedule the notification: %@", error);
        }];
    } else {
        NSLog(@"[GodotLocalNotification] Unsupport");
    }
}

void LocalNotification::cancel(const int &tag) {
    NSString *_identifier = [NSString stringWithFormat:@"ln_%d", tag];
    if (@available(iOS 10.0, *)) {
        [UNUserNotificationCenter.currentNotificationCenter removePendingNotificationRequestsWithIdentifiers:@[_identifier]];
    } else {
        NSLog(@"[GodotLocalNotification] Unsupport");
    }
}
