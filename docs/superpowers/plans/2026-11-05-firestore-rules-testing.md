# Firestore Subscription Rules Testing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prove the production subscription security rules with the official Firestore Emulator and restrict reminder days to the five values supported by the app.

**Architecture:** A small Node test package under `test/firestore_rules/` will load the repository's real `firestore.rules` into Firebase's official rules unit-testing library. Firebase CLI will start a local Firestore Emulator, execute the tests, and stop it; no cloud database will be contacted.

**Tech Stack:** Firebase CLI, Firestore Emulator, Node.js, Mocha 12.0.3, `@firebase/rules-unit-testing` 6.0.0, Firebase JavaScript SDK 13.2.0, existing Flutter test suite.

**Local runtime:** Node 24.4.1 is already available. Firestore Emulator commands must explicitly use the installed Java 24 runtime at `/Users/aoyulin/Library/Java/JavaVirtualMachines/openjdk-24/Contents/Home`, because the shell default is Java 17.

---

## File structure

- Create `test/firestore_rules/package.json`: isolated official rules-test dependencies and test command.
- Create `test/firestore_rules/test/subscription_rules.test.js`: production-rule behavior tests.
- Modify `firestore.rules`: narrow `reminderDays` to `1`, `3`, `7`, `15`, or `30` after the new test demonstrates the current rule is too broad.
- Modify `test/firestore_rules_test.dart`: retain the lightweight rules-file wiring check and remove the simplified fake-rules behavior test.
- Modify `firebase.json`: add a stable local Firestore Emulator port used only during testing.

### Task 1: Add the official emulator test harness

**Files:**
- Create: `test/firestore_rules/package.json`
- Create: `test/firestore_rules/test/subscription_rules.test.js`
- Modify: `firebase.json`

- [ ] **Step 1: Add the isolated Node test package**

Create `test/firestore_rules/package.json`:

```json
{
  "name": "subvigil-firestore-rules-tests",
  "private": true,
  "type": "module",
  "scripts": {
    "test": "mocha --timeout 15000 \"test/**/*.test.js\""
  },
  "devDependencies": {
    "@firebase/rules-unit-testing": "6.0.0",
    "firebase": "13.2.0",
    "mocha": "12.0.3"
  }
}
```

- [ ] **Step 2: Configure the local emulator port**

Add this top-level entry to `firebase.json` without changing the existing Firestore or Flutter configuration:

```json
"emulators": {
  "firestore": {
    "port": 8080
  },
  "ui": {
    "enabled": false
  }
}
```

- [ ] **Step 3: Install only the rules-test dependencies**

Run:

```bash
npm install --prefix test/firestore_rules
```

Expected: `test/firestore_rules/package-lock.json` is created and npm completes without dependency errors.

- [ ] **Step 4: Write tests against the production rules file**

Create `test/firestore_rules/test/subscription_rules.test.js`:

```javascript
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'mocha';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const projectId = 'demo-subvigil-rules';
const rules = readFileSync(
  new URL('../../../firestore.rules', import.meta.url),
  'utf8',
);

let testEnvironment;

function validSubscription(overrides = {}) {
  return {
    serviceName: 'Netflix',
    category: 'Entertainment',
    amountMinor: 1799,
    currencyCode: 'USD',
    billingCycle: 'monthly',
    nextPayment: Timestamp.fromDate(new Date('2026-11-20T08:00:00Z')),
    trialEnds: null,
    reminderDays: 3,
    status: 'active',
    createdAt: Timestamp.fromDate(new Date('2026-11-05T08:00:00Z')),
    updatedAt: Timestamp.fromDate(new Date('2026-11-05T08:00:00Z')),
    ...overrides,
  };
}

function subscriptionRef(database, uid, id = 'subscription-1') {
  return doc(database, 'users', uid, 'subscriptions', id);
}

async function seedSubscription(uid, id = 'subscription-1') {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(subscriptionRef(context.firestore(), uid, id), validSubscription());
  });
}

describe('production subscription rules', () => {
  before(async () => {
    testEnvironment = await initializeTestEnvironment({
      projectId,
      firestore: { rules },
    });
  });

  beforeEach(async () => {
    await testEnvironment.clearFirestore();
  });

  after(async () => {
    await testEnvironment.cleanup();
  });

  it('denies unauthenticated reads and writes', async () => {
    const database = testEnvironment.unauthenticatedContext().firestore();
    const reference = subscriptionRef(database, 'user-a');

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, validSubscription()));
  });

  it('allows an owner to create, read, update, and delete valid data', async () => {
    const database = testEnvironment.authenticatedContext('user-a').firestore();
    const reference = subscriptionRef(database, 'user-a');

    await assertSucceeds(setDoc(reference, validSubscription()));
    await assertSucceeds(getDoc(reference));
    await assertSucceeds(
      updateDoc(reference, {
        amountMinor: 2099,
        reminderDays: 7,
        updatedAt: Timestamp.fromDate(new Date('2026-11-06T08:00:00Z')),
      }),
    );
    await assertSucceeds(deleteDoc(reference));
  });

  it('denies reading and writing another user subscription', async () => {
    await seedSubscription('user-b');
    const database = testEnvironment.authenticatedContext('user-a').firestore();
    const existing = subscriptionRef(database, 'user-b');
    const newReference = subscriptionRef(database, 'user-b', 'subscription-2');

    await assertFails(getDoc(existing));
    await assertFails(setDoc(newReference, validSubscription()));
    await assertFails(updateDoc(existing, { amountMinor: 999 }));
    await assertFails(deleteDoc(existing));
  });

  it('denies missing and unexpected fields', async () => {
    const database = testEnvironment.authenticatedContext('user-a').firestore();
    const missingName = validSubscription();
    delete missingName.serviceName;

    await assertFails(
      setDoc(subscriptionRef(database, 'user-a', 'missing'), missingName),
    );
    await assertFails(
      setDoc(
        subscriptionRef(database, 'user-a', 'unexpected'),
        validSubscription({ ownerUid: 'user-a' }),
      ),
    );
  });

  it('denies unsupported values and field types', async () => {
    const database = testEnvironment.authenticatedContext('user-a').firestore();
    const invalidCases = [
      { currencyCode: 'EUR' },
      { billingCycle: 'daily' },
      { status: 'cancelled' },
      { amountMinor: 17.99 },
      { nextPayment: '2026-11-20' },
    ];

    for (const [index, invalidFields] of invalidCases.entries()) {
      await assertFails(
        setDoc(
          subscriptionRef(database, 'user-a', `invalid-${index}`),
          validSubscription(invalidFields),
        ),
      );
    }
  });

  it('allows only reminder values supported by the app', async () => {
    const database = testEnvironment.authenticatedContext('user-a').firestore();

    for (const days of [1, 3, 7, 15, 30]) {
      await assertSucceeds(
        setDoc(
          subscriptionRef(database, 'user-a', `allowed-${days}`),
          validSubscription({ reminderDays: days }),
        ),
      );
    }

    for (const days of [0, 2, 14, 31, 365]) {
      await assertFails(
        setDoc(
          subscriptionRef(database, 'user-a', `denied-${days}`),
          validSubscription({ reminderDays: days }),
        ),
      );
    }
  });

  it('preserves createdAt while allowing valid updates', async () => {
    await seedSubscription('user-a');
    const database = testEnvironment.authenticatedContext('user-a').firestore();
    const reference = subscriptionRef(database, 'user-a');

    await assertFails(
      updateDoc(reference, {
        createdAt: Timestamp.fromDate(new Date('2026-11-06T08:00:00Z')),
      }),
    );
    await assertSucceeds(
      updateDoc(reference, {
        reminderDays: 15,
        updatedAt: Timestamp.fromDate(new Date('2026-11-06T08:00:00Z')),
      }),
    );
  });
});
```

- [ ] **Step 5: Run the official tests and verify the expected failure**

Run:

```bash
JAVA_HOME=/Users/aoyulin/Library/Java/JavaVirtualMachines/openjdk-24/Contents/Home PATH=/Users/aoyulin/Library/Java/JavaVirtualMachines/openjdk-24/Contents/Home/bin:$PATH firebase emulators:exec --only firestore --project demo-subvigil-rules "npm --prefix test/firestore_rules test"
```

Expected: the suite fails only because current rules still accept unsupported reminder values such as `2`, `14`, `31`, and `365`. This proves the new test detects the overly broad production rule.

### Task 2: Restrict the production reminder-day rule

**Files:**
- Modify: `firestore.rules:48-50`
- Test: `test/firestore_rules/test/subscription_rules.test.js`

- [ ] **Step 1: Replace the broad reminder range**

Replace:

```text
&& data.reminderDays is int
&& data.reminderDays >= 0
&& data.reminderDays <= 365
```

with:

```text
&& data.reminderDays is int
&& data.reminderDays in [1, 3, 7, 15, 30]
```

- [ ] **Step 2: Run the official emulator tests**

Run:

```bash
JAVA_HOME=/Users/aoyulin/Library/Java/JavaVirtualMachines/openjdk-24/Contents/Home PATH=/Users/aoyulin/Library/Java/JavaVirtualMachines/openjdk-24/Contents/Home/bin:$PATH firebase emulators:exec --only firestore --project demo-subvigil-rules "npm --prefix test/firestore_rules test"
```

Expected: all seven official rules tests pass.

- [ ] **Step 3: Commit the official test coverage and rule correction**

```bash
git add firebase.json firestore.rules test/firestore_rules/package.json test/firestore_rules/package-lock.json test/firestore_rules/test/subscription_rules.test.js
git commit -m "test: verify Firestore subscription rules"
```

### Task 3: Remove the obsolete simplified behavior test

**Files:**
- Modify: `test/firestore_rules_test.dart`

- [ ] **Step 1: Reduce the Flutter test to the lightweight wiring check**

Replace `test/firestore_rules_test.dart` with:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('production rules contain the owner-only subscription path', () {
    final rules = File('firestore.rules').readAsStringSync();

    expect(
      rules,
      contains('match /users/{uid}/subscriptions/{subscriptionId}'),
    );
    expect(rules, contains('request.auth.uid == uid'));
    expect(rules, contains('validSubscription(request.resource.data)'));
    expect(rules, contains('data.reminderDays in [1, 3, 7, 15, 30]'));
  });
}
```

- [ ] **Step 2: Run the focused Flutter rules test**

Run:

```bash
fvm flutter test test/firestore_rules_test.dart
```

Expected: the lightweight wiring test passes.

- [ ] **Step 3: Commit the obsolete-test cleanup**

```bash
git add test/firestore_rules_test.dart
git commit -m "test: remove simplified Firestore rules fake"
```

### Task 4: Complete local verification

**Files:**
- Verify only; no additional production files should change.

- [ ] **Step 1: Run static analysis**

Run:

```bash
fvm flutter analyze
```

Expected: `No issues found!`

- [ ] **Step 2: Run all Flutter tests**

Run:

```bash
fvm flutter test
```

Expected: all Flutter tests pass.

- [ ] **Step 3: Re-run the official production rules tests**

Run:

```bash
JAVA_HOME=/Users/aoyulin/Library/Java/JavaVirtualMachines/openjdk-24/Contents/Home PATH=/Users/aoyulin/Library/Java/JavaVirtualMachines/openjdk-24/Contents/Home/bin:$PATH firebase emulators:exec --only firestore --project demo-subvigil-rules "npm --prefix test/firestore_rules test"
```

Expected: all seven official rules tests pass and the emulator shuts down cleanly.

- [ ] **Step 4: Confirm scope and repository state**

Run:

```bash
git status --short
git diff origin/main..HEAD -- lib/pages/add_item_page.dart
```

Expected: no uncommitted files and no new Add Item changes from this work. No Firebase deploy command is run.
