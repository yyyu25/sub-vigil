# Firebase Messaging

SubVigil uses Firebase project `subvigil-51574` and the existing Android app.
Settings → Notifications requests Android permission and registers this device
with FCM. Turning the switch off stops auto-registration and deletes its token.
The switch remains a device preference. While signed in, the app also registers
this device for that account's automatic reminders.

When the app is open and signed in, a push shows an in-app alert with **View**.
When it is in the background, Android displays the notification. Tapping it
opens **Subscriptions**, after sign-in if needed. Send a notification with a
title and body. This flow does not use data-only messages or arbitrary routes
from the payload.

## Test on Android

1. Run `flutter run -d <android-device-id>` on a device or emulator with Google
   Play services. Sign in, go to **Settings**, enable **Notifications**, and
   allow the Android permission.
2. In the debug app, tap **Copy push test token**. Android's clipboard belongs
   to the device; with a desktop emulator, enable clipboard sharing if needed.
3. In [Firebase Messaging](https://console.firebase.google.com/project/subvigil-51574/notification),
   compose a notification such as “SubVigil test” and use **Send test message**
   with that one registration token. No campaign needs to be published.
4. Test once with the app in the foreground and tap **View**. Test again with
   the app in the background and tap the Android notification. Both should
   open **Subscriptions**. To check a cold start, swipe the app away from
   Recents and repeat; do not force-stop it in Android Settings.

The debug token is used only for targeted tests. Keep test messages generic;
device notification delivery is independent of who is signed into the app.
For the scheduled bill/trial sender, deployment and testing, see
[Automatic reminders](automatic-reminders.md).
