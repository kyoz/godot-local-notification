<h1 align="center">
  <br>
  <img src="./icon.png" alt="Godot Local Notification" width=512>
  <br>
  Godot Local Notification
  <br>
</h1>

<h4 align="center">Godot plugin to send Local Notification on Android/iOS. Supports Godot 3 & 4</a>.</h4>

<p align="center">
  <a href="https://github.com/kyoz/godot-local-notification/releases">
    <img src="https://img.shields.io/github/v/tag/kyoz/godot-local-notification?label=Version&style=flat-square">
  </a>
  <span>&nbsp</span>
  <a href="https://github.com/kyoz/godot-local-notification/actions">
    <img src="https://img.shields.io/github/actions/workflow/status/kyoz/godot-local-notification/release.yml?label=Build&style=flat-square&color=00ad06">
  </a>
  <span>&nbsp</span>
  <a href="https://github.com/kyoz/godot-local-notification/releases">
    <img src="https://img.shields.io/github/downloads/kyoz/godot-local-notification/total?style=flat-square&label=Downloads&color=de3f00">
  </a>
  <span>&nbsp</span>
  <img src="https://img.shields.io/github/stars/kyoz/godot-local-notification?style=flat-square&color=c99e00">
  <span>&nbsp</span>
  <img src="https://img.shields.io/github/license/kyoz/godot-local-notification?style=flat-square&color=fc7b03">
</p>

<p align="center">
  <a href="#about">About</a> •
  <a href="#caution">Caution</a> •
  <a href="#installation">Installation</a> •
  <a href="#customize">Customize</a> •
  <a href="#usage">Usage</a> •
  <a href="#api">API</a> •
  <a href="#contribute">Contribute</a> •
  <a href="https://github.com/kyoz/godot-local-notification/releases">Downloads</a> 
</p>

<p align="center">
  <img src="./demo.jpg" style="max-width: 580px; border-radius: 24px">
</p>

# About

This plugin helps send Local Notifications (Android/iOS). Send oneshot or daily notifications at a specified time to user.

This plugin only handles Local Notification, it does NOT support Remote Notification.

Built using automation scripts combined with CI/CD to help speed up the release progress as well as the release of hotfixes which save some of our time.

Supports Godot 3 & 4.

# Caution

This plugin supports the latest Android (13+) and iOS. But there are some things you should know before using.

The notification time may be delayed by a few seconds or in worst cases, minutes. For instance, when the user turn on Battery Optimizaztion mode, the notifications will be further delayed or even not displayed. That's because I'm avoiding using `unsafe` permissions (Android). It's risky and can crash your app/game, which is not worth it.

On iOS, the minimum `repeat_interval` is 60 seconds, and `showRepeating()` ignores `interval`: the first notification shows after `repeat_interval`.

On Android, the system removes all scheduled notifications when the device restarts. Schedule them again when the player opens your game.

You shouldn't abuse too many notifications and annoy the user. Schedule notifications at specific moments like when player's energy is full, when a tree grows or something like that...

When pushing a set of notifications, try to store their tag somewhere, in case you want to remove them and schedule a new set.

# Installation

Download the plugin from [Releases](https://github.com/kyoz/godot-local-notification/releases). Choose the files that match your Godot version:

- `android-template-<godot version>.zip` for Android
- `ios-template-<godot version>.zip` for iOS

Then follow the guide for your version: [Godot 4.2+](#godot-42) or [Godot 3.x, 4.0, 4.1](#godot-3x-40-41).

## Godot 4.2+

### Android

1. Extract the Android zip to the root folder of your project (where `project.godot` is).
2. Open `Project > Project Settings > Plugins` and enable `LocalNotification`.
3. Open `Project > Install Android Build Template...` and install it, if you haven't yet.
4. Open `Project > Export...`, select your Android preset and enable `Use Gradle Build`.

The notification permission is already included in the plugin, you don't have to enable it.

> **Upgrading from an old version?** Remove `LocalNotification.gdap` and `local-notification-release.aar` from `android/plugins` first, or the build can fail because of duplicate classes. Please update the autoload file too.

### iOS

1. Extract the iOS zip to `ios/plugins` in your project.
2. Open `Project > Export...`, select your iOS preset and enable `Local Notification` in the `Plugins` section.

### Autoload

1. Download [LocalNotification.gd](./autoload/godot_4/LocalNotification.gd) and put it in your project, for example `autoload/LocalNotification.gd`.
2. Open `Project > Project Settings > Globals > Autoload` (or the `Autoload` tab on older versions) and add it with the name `LocalNotification`.

Your project should look like this:

```
your_project/
├── addons/
│   └── local-notification/
│       ├── local-notification-release.aar
│       ├── local_notification_export_plugin.gd
│       └── plugin.cfg
├── autoload/
│   └── LocalNotification.gd
├── ios/
│   └── plugins/
│       └── local-notification/
│           ├── local-notification.debug.a
│           ├── local-notification.gdip
│           └── local-notification.release.a
└── project.godot
```

Now go to [Usage](#usage).

## Godot 3.x, 4.0, 4.1

### Android

1. Install the Android build template, and enable the [custom/Gradle build](https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html) in your Android export preset.
2. Extract the Android zip to `android/plugins` in your project.
3. In your Android export preset, enable the `Local Notification` plugin.

### iOS

1. Extract the iOS zip to `ios/plugins` in your project.
2. Enable the `Local Notification` plugin in your iOS export preset.

### Autoload

Download the autoload file for [Godot 3](./autoload/godot_3/LocalNotification.gd) or [Godot 4](./autoload/godot_4/LocalNotification.gd), then add it to your project's Autoload list with the name `LocalNotification`.

# Customize

On Android, you can change the color of notifications by adding `notification-color.xml` to your app's `android/build/res/values` folder with the following content:

```
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="notification_color">#000000</color>
</resources>
```

The default color is black (#000000).

You should also use [this](https://romannurik.github.io/AndroidAssetStudio/icons-notification.html) or [Image Asset Studio](https://developer.android.com/studio/write/create-app-icons) (in Android Studio) to generate your notification icon, and put them in mipmap folders.

The name of the notification icon must be `notification_icon.png`

```
android/build/res/mipmap*/notification_icon.png
```

On iOS, the notification icon will be the your App Icon so there's no need to do anything except designing your beautiful icon.

# Usage

Call `init()` once, before using the others.

Godot 4:

```gdscript
func _ready() -> void:
	LocalNotification.init()
	LocalNotification.requestPermission()

	# Wait until the player answers the permission dialog
	await LocalNotification.on_permission_request_completed

	if LocalNotification.isPermissionGranted():
		# Show after 30 seconds, with the tag 10
		LocalNotification.show("Title", "Message", 30, 10)
```

On Godot 3, use `yield` instead of `await`:

```gdscript
yield(LocalNotification, "on_permission_request_completed")
```

Why do you have to call `init()`? From my experience when using many plugins, initializing all of them on `_ready()` is not a good idea, so you can choose when to do it (while showing a loading scene, for example). If you don't want to call it yourself, rename `init()` to `_ready()` in the autoload file.

For more details, see [examples](./example/).

# API

## Methods

> `isPermissionGranted`() -> bool

Used to check current status of permission. Returns `true` if permission is granted, `false` if it is not granted or denied.

> `requestPermission`() -> void

Used to request permission to push local notification. On Android <= 12, the permission is always granted. But you should call it anyway to have a clean code base across all versions and platforms.

> `openAppSetting`() -> void

Used to open App Settings. When the user has denied once on iOS and twice on Android, the permission dialog will never appear again. So I make this handy method for the user to jump to App Settings so they can re-activate notification.

*WARNING*: If `isPermissionGranted()` still returns `false` after calling `requestPermission()`, it means the user has denied the permission. You can use this function to help them easily toggle notification on. But you should prompt the user, e.g. with a dialog, to let them know whether to open App Settings or not. Don't just jump out of the app without any pre-notice, they will be confused and may be discouraged to re-open your app :(

> `show`(title, message, interval, tag) -> void

Used to show a notification after `interval` seconds. `interval` must be greater than 0. And on `iOS` the notification may not be displayed if the app is running on the foreground.

> `showRepeating`(title, message, interval, repeat_interval, tag) -> void

Similar to `show()`, but the notification will be pushed once every `repeat_interval`.

> `showDaily`(title, message, at_hour, at_minute, tag) -> void

Show a daily notification at your chosen hour and minute.

> `cancel`(tag) -> void

Cancel notifications with this `tag`. When pushing a set of notifications, try to store their tag somewhere, in case you want to remove them and schedule a new set.

## Signals

```gdscript
signal on_permission_request_completed() # emits when the permission request flow is completed
```

# Contribute

I want to help contribute to the Godot community so I create these plugins. I've prepared almost everything to help simplify and speed up the development and release progress.

With only one command, you can build and release this plugin. Read [DEVELOP.md](./DEVELOP.md) for more information.

If you find bugs, please open issues.

If you have time to fix bugs or improve the plugins, please open a PR. It's always welcomed and appreciated.

# License

MIT © [Kyoz](mailto:banminkyoz@gmail.com)