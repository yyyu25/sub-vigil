# Automatic reminders

The Flutter app remains Dart. `functions/` is a small JavaScript Firebase backend
so reminders can be sent while the app is closed.

One scheduled function, `sendBillReminders`, checks every five minutes. It uses
each subscription's `reminderDays` and the account's saved reminder time (9 AM
when missing), interpreted in the registered device's IANA time zone. Delivery
is approximate, not an exact alarm. A missed check can catch up until the end of
the payment day. Older payment dates are skipped.

The app registers the signed-in UID, device token and time zone in
`reminderDevices`. Registration updates on launch/resume and token refresh.
Turning notifications off removes it. Sign-out disconnects reminders before
removing authentication; a connection error can require retrying sign-out.
`reminderDeliveries` is server-only and prevents normal repeat sends for the same
device, subscription and payment occurrence. A trial ending on the first-payment
date produces one combined notification. Invalid device tokens are removed.

## Handoff for recurring-date work (YA)

- Keep `nextPayment` in Firestore current when advancing a subscription.
  Computing a future date only inside Home does not update the reminder sender.
- Keep the existing `status`, `reminderDays`, `amountMinor`, `currencyCode` and
  `serviceName` fields. The sender only reads subscriptions; it never advances
  payment dates or marks them paid.
- Once a trial ends, clear its active trial state or retain a historical
  `trialEnds` separately from the new payment date. The current rules require
  `trialEnds == nextPayment` whenever `trialEnds` is non-null; coordinate any
  rule/model change in YA's branch. Historical trial dates do not trigger
  another trial-ending reminder.

## Activate after merging

The function and new registration rules must be deployed before automatic
reminders work in the shared Firebase project:

```sh
npm --prefix functions ci
firebase deploy --only firestore:rules,functions:reminders --project subvigil-51574
```

This creates one recurring Cloud Scheduler job on the existing Blaze project.
The function has zero minimum instances, one maximum instance and a five-minute
check interval. Scheduler, function and Firestore usage is billed under the
project's existing Blaze plan. Running local tests does not deploy this job.

## Manual check

1. Run the updated Android app, sign in, enable Notifications and allow permission.
2. In Settings, save a reminder time a few minutes ahead in the device's local time.
3. Add a subscription due tomorrow with a 1-day reminder. Background the app.
4. Allow the next five-minute scheduled check to run. A payment notification
   should arrive; tapping it opens Subscriptions. Repeat with a free trial.
5. Repeat the scheduler check: the same occurrence should not send again. Turn
   Notifications off and confirm future checks do not target this device.

For a faster development check, run the deployed `firebase-schedule-sendBillReminders-us-central1`
job manually in Google Cloud Scheduler after the reminder's local time is due.

## Local checks

```sh
flutter analyze
flutter test
npm --prefix functions test
firebase emulators:exec --only firestore --project demo-subvigil-rules 'npm --prefix functions test && npm --prefix test/firestore_rules test'
```

The sender integration tests use the local Firestore emulator and a fake FCM
sender. They verify targeting, duplicate prevention, overlapping runs, edits,
removal and retry; they do not send real notifications.
