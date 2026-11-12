# SubVigil

Subscription manager built with Flutter.

```sh
flutter pub get
flutter run -d <android-device-id>
```

Home, Add Item and Settings share a fixed header, ad banner and bottom navigation.
The four main routes are `/home`, `/subscriptions`, `/add-item` and `/settings`.

Startup includes a short animated subscription-card intro while Firebase loads.
See [Animated startup](docs/startup-animation.md) for behavior and checks.

Email/password registration, sign-in and sign-out use Firebase Authentication.
Signed-out users are redirected to `/login`; Settings shows the signed-in email.
Android is configured for Firebase project `subvigil-51574`.

Add Item supports form validation, category/date pickers, billing cycles,
trial details and reminder selection. Subscriptions are saved per account in
Firestore and shared between Home and Subscriptions.

Home displays a spending summary, the next expected payment and other upcoming
payments within 30 days. Subscriptions supports an alphabetical list with search
and category filters, as well as a monthly calendar with recurring payment
indicators and selectable payment details. Weekly, monthly and yearly payment
dates are calculated dynamically from the stored `nextPayment` date and
`billingCycle`, without automatically updating Firestore. The notification
sender uses the same recurring-date rules.

Voice entry uses the Android microphone and speech recognition service. Start
listening, say a service name, then review or edit it before applying it. Typing
remains available if speech recognition cannot be used. Automatic bill/trial
reminders use a Firebase job that checks every five minutes. Deploy its function
and rules after future backend changes. The current sender is deployed and live
checks passed; see [Automatic reminders](docs/automatic-reminders.md).
See [Voice input](docs/voice-input.md) for the Android check.

Settings includes Android push notifications, reminder timing, voice preferences,
USD currency, language selection and an ad-free Pro preview. The push preference
is stored on the device. Default reminder days and time are saved per account
and restored on sign-in. Other preview preferences reset on restart or sign-out. See
[Firebase Messaging](docs/firebase-messaging.md) to send a test push.
The Pro upgrade is still a preview and does not charge users.

Android build: JDK 17 or 21; checked with Flutter 3.47.5 and JDK 21.

For the database integration, use the authenticated UID and listen for account
changes. See [Firebase Auth handoff](docs/firebase-auth.md).

Checks: `flutter analyze` and `flutter test`.

Cloud reminder settings use `users/{uid}/settings/preferences`. To enable them
in the shared Firebase project, deploy the reviewed `firestore.rules` from `main`:

```sh
firebase deploy --only firestore:rules --project subvigil-51574
```
