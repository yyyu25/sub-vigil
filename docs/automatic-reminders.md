# Automatic reminders

The Flutter app remains Dart. `functions/` is a small JavaScript Firebase backend
so reminders can be sent while the app is closed.

One scheduled function, `sendBillReminders`, checks every five minutes. It uses
each subscription's `reminderDays` and the account's saved reminder time (9 AM
when missing), interpreted in the registered device's IANA time zone. Delivery
is approximate, not an exact alarm. The stored `nextPayment` is the original
billing anchor. Like the Flutter UI, the sender calculates the next weekly,
monthly or yearly occurrence on or after today without updating Firestore.
Month-end and leap-year dates clamp to the last day of that month, retaining the
original billing day for later months. A missed check can catch up until the end
of the calculated payment day.

The app registers the signed-in UID, device token and time zone in
`reminderDevices`. Registration updates on launch/resume and token refresh.
Turning notifications off removes it. Sign-out disconnects reminders before
removing authentication; a connection error can require retrying sign-out.
`reminderDeliveries` is server-only and prevents normal repeat sends for the same
device, subscription and payment occurrence. A trial ending on the first-payment
date produces one combined notification. After that trial date passes, later
cycles receive normal bill reminders. Invalid device tokens are removed.

## Handoff for recurring-date work (YA)

- Keep `nextPayment` as the billing anchor and `billingCycle` as `weekly`,
  `monthly` or `yearly`. Home/list/calendar and the sender now calculate the
  current occurrence from the same anchor; no monthly rewrite is needed.
- Keep the existing `status`, `reminderDays`, `amountMinor`, `currencyCode` and
  `serviceName` fields. The sender only reads subscriptions; it never advances
  payment dates or marks them paid.
- The original `trialEnds` can stay historical. Only an occurrence matching
  that date gets a trial notice. This respects the existing rule requiring
  `trialEnds == nextPayment` when non-null.
- `functions/test/fixtures/recurring-dates.json` covers the dates checked against
  Flutter's `nextPaymentOnOrAfter`, including month-end and leap-year behavior.

## Deployment

The function and registration rules were deployed to `subvigil-51574` and verified
on the Android emulator on November 10, 2026. Deploy future backend/rule changes
with:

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
6. Repeat with a past anchor whose next weekly/monthly/yearly occurrence is
   tomorrow. Confirm the screen and notification dates match and the stored
   anchor stays unchanged. Also check an expired trial produces a normal bill
   reminder, while a current trial produces one trial/first-charge reminder.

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

## Live check — November 10, 2026

- Real five-minute scheduled run delivered bill and trial reminders while the
  Android emulator app process was stopped (without Android force-stop).
- Notification amounts/dates were correct; bill and trial taps opened Subscriptions.
- Before-time run: 0 sends. Repeat run: 0 sends, 3 skipped. All runs: 0 failures.
- Turning Notifications off removed the registration; a newly eligible bill
  received nothing on the next triggered check.
- Temporary records were removed and original reminder settings restored.

The optional Artifact Registry image cleanup policy remains unchanged.

## Recurring-date alignment check — November 11, 2026

- Backend deployed as revision `sendbillreminders-00002-wey` from commit `09165cc`.
- Actual Flutter helper and backend matched all 15 date fixtures; 34 backend,
  11 rule and 61 Flutter tests passed, with Flutter analysis clean.
- The automatic 14:33 local run sent five correct November 12 notices for old
  weekly/monthly/yearly anchors, a current trial and an expired trial. Original
  anchors, trial dates and update timestamps remained unchanged.
- No test notice sent before 14:30; a repeat run sent zero duplicates. Bill and
  trial taps opened Subscriptions. Opt-out suppressed a newly eligible bill.
- The emulator lost internet during the first opt-out attempt. Cold-starting
  it with refreshed DNS restored connectivity; the opt-out check then passed.
  Temporary records were removed and original reminder settings restored.
