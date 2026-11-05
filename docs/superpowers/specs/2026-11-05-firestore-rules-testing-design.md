# Firestore Subscription Rules Test Design

## Goal

Verify the production `firestore.rules` file locally with the official Firebase Firestore Emulator before those rules are deployed to the cloud.

## Scope

This work belongs to YA's shared subscription database and security-rule responsibilities. It will not change Add Item, Settings, authentication UI, or FCM behavior. It will not deploy rules or write data to the cloud Firebase project.

## Test approach

Use Firebase's official rules unit-testing library against the local Firestore Emulator. The tests will load the existing `firestore.rules` file and use temporary authenticated and unauthenticated test contexts.

The test data will exist only inside the emulator and will be cleared between tests.

## Required behavior

The tests will prove that:

1. An unauthenticated client cannot read or write subscriptions.
2. A signed-in user can create, read, update, and delete a valid subscription under their own UID.
3. A signed-in user cannot read, create, update, or delete another user's subscription.
4. A subscription is rejected when required fields are missing or unexpected fields are added.
5. A subscription is rejected for an unsupported currency, billing cycle, status, or field type.
6. `reminderDays` must be one of the five values supported by Add Item and Settings: `1`, `3`, `7`, `15`, or `30`.
7. `createdAt` cannot be changed during an update.
8. Allowed fields such as `updatedAt`, amount, and reminder days can be changed when the resulting document remains valid.

## Files and commands

- Keep the production policy in `firestore.rules` as the single source of truth and narrow its current `0` through `365` reminder range to the five supported values.
- Add a small Node-based rules test setup under `test/firestore_rules/`.
- Add only the packages needed for official Firebase rules testing.
- Add a project command that runs the tests through `firebase emulators:exec`.
- Retain the existing Flutter test that checks the rules file is present; remove its simplified fake-rules behavior test after the official tests cover that behavior.

## Verification

Completion requires:

1. The new official emulator rules tests pass.
2. `fvm flutter analyze` reports no issues.
3. The complete Flutter test suite passes.
4. No Firebase cloud deployment occurs.

## Out of scope

- Deploying rules to `subvigil-51574`.
- Connecting Add Item to `addSubscription`.
- Editing authentication behavior or UID generation.
- Testing Home or Subscriptions against the live cloud database.
