# Firebase Auth

- Project: `subvigil-51574`
- Android package: `com.subvigil.sub_vigil`
- Email/Password provider is enabled in Firebase Console.
- FlutterFire is pinned to `firebase_core 4.15.2` and `firebase_auth 6.7.1`
  for compatibility with the existing Android toolchain. Coordinate dependency
  updates when adding Firestore; the newest major SDK needs newer Kotlin.
- Shared client configuration: `lib/firebase_options.dart` and
  `android/app/google-services.json`. These are not service-account credentials.

`main.dart` initializes Firebase once. `AuthController` exposes the current
`user`, `uid`, and session readiness; the router listens to it. Screens should
not navigate manually after sign-in or sign-out.

For YA's Firestore integration, `FirebaseAuth.instance.authStateChanges()` is
the same underlying session stream. Use the signed-in user's `uid` to scope
subscriptions, cancel database listeners and clear cached data on sign-out or
account changes, and enforce ownership with Firestore rules. Do not use email
as the document owner key. The subscription repository uses this UID.

Reminder defaults load from the signed-in user's `users/{uid}/settings/preferences`
document. The push preference is stored on the device; see
[Firebase Messaging](firebase-messaging.md). Other preview preferences reset
when accounts change. Password reset, email verification and store payments
are not included.

## Android integration check

Start the local Auth emulator in one terminal (Firebase CLI required):

```sh
firebase emulators:start --only auth --project demo-subvigil-auth --config firebase.emulator.json
```

With an Android emulator running, use another terminal:

```sh
flutter test integration_test/auth_flow_test.dart -d emulator-5554
```

The test uses a separate demo Firebase app and local users. It checks registration,
session restoration when rebuilding the app, sign-out, wrong-password errors and
sign-in with the same UID. It does not create real cloud accounts. Use normal
`flutter run` and your own test account to check the live project's provider setup.
