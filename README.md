# SubVigil

Subscription manager built with Flutter.

```sh
flutter pub get
flutter run
```

Home and Add Item share a fixed header, ad banner and bottom navigation.
The four routes are `/home`, `/subscriptions`, `/add-item` and `/settings`.
Subscriptions and Settings currently have placeholders.

Add Item supports form validation, category/date pickers, billing cycles,
trial details, reminder selection and a confirmation sheet. `onSaved` returns a
`SubscriptionDraft` for later state/storage integration.

Voice entry is a clearly labeled UI preview with an editable example; it does
not record audio. Database storage and notification scheduling are not connected.

Android build: JDK 17 or 21; checked with Flutter 3.47.5 and JDK 21.
