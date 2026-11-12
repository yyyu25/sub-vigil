# Animated startup

SubVigil opens with three subscription cards (Music, Video and Cloud). They gather into a calendar checkmark, a reminder bell wiggles, and the app name appears. The Flutter sequence takes 1.8 seconds, followed by a 0.2-second fade into the app.

- `lib/startup/splash_screen.dart`: one AnimationController with staggered intervals; no extra package or video asset.
- `lib/startup/app_startup.dart`: initializes Firebase concurrently and keeps the real app mounted behind the intro so auth restoration and notification routing can proceed. Interaction and accessibility focus are blocked until reveal.
- `lib/main.dart`: supplies the first-frame rasterization future. Waiting for this before playback prevents Android's native launch layer from hiding the early card animation.
- Android launch/launcher resources use the matching calendar mark and pale background. The small notification icon is a separate monochrome drawable.

The animation runs once per app process, not on normal resume or tab changes. Reduce-motion skips the card/bell sequence. Slow initialization shows a loading indicator; failure offers Retry without replaying the intro. The authenticated app and its routes are unchanged.

## Verification (November 11, 2026)

- `flutter analyze`: clean.
- `flutter test`: 70 passed, including concurrent initialization, delayed first frame, failure/retry, reduced motion, large text/landscape, disposal, signed-out startup and a cold-launch notification destination.
- `flutter build apk --debug`: passed.
- Android API 36 emulator: the complete card/calendar/bell sequence is visible; signed-in startup opens Home; returning from the launcher preserves Settings without replaying the intro.
- Live FCM retest passed for both background resume and a stopped app process. Before the cold test, `pidof` confirmed no app process; tapping the notification played the intro and opened Subscriptions. Taps used explicit display 0 and fresh notification bounds. Notifications was restored to Off and the temporary device registration was removed. No application code changes were needed for the retest.

To repeat the manual check: with notifications enabled, background the app, send a Firebase test notification and tap it. A fresh app process should play the intro and reveal Subscriptions. Normal resume should retain the current page. Android's native launch time is additional to the 1.8-second Flutter sequence.
