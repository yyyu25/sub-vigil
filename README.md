# SubVigil

Subscription manager built with Flutter.

```sh
flutter pub get
flutter run
```

Home, Add Item and Settings share a fixed header, ad banner and bottom navigation.
The four routes are `/home`, `/subscriptions`, `/add-item` and `/settings`.
Subscriptions currently has a placeholder.

Add Item supports form validation, category/date pickers, billing cycles,
trial details, reminder selection and a confirmation sheet. `onSaved` returns a
`SubscriptionDraft` for later state/storage integration.

Voice entry is a clearly labeled UI preview with an editable example; it does
not record audio. Database storage and notification scheduling are not connected.

Settings includes notifications, reminder timing, voice preferences, USD currency,
language selection and an ad-free Pro preview. Preferences carry across tabs and
apply to new Add Item forms, but reset on restart. This prototype displays English
and USD only. Pro/restore actions do not charge or verify a store purchase.

Android build: JDK 17 or 21; checked with Flutter 3.47.5 and JDK 21.
