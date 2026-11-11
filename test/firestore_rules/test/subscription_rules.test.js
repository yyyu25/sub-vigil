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
  serverTimestamp,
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
    await setDoc(
      subscriptionRef(context.firestore(), uid, id),
      validSubscription(),
    );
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

  it('allows whole-day subscription reminders from 0 to 365', async () => {
    const database = testEnvironment.authenticatedContext('user-a').firestore();

    for (const days of [0, 1, 7, 30, 365]) {
      await assertSucceeds(
        setDoc(
          subscriptionRef(database, 'user-a', `allowed-${days}`),
          validSubscription({ reminderDays: days }),
        ),
      );
    }

    for (const days of [-1, 1.5, 366]) {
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

  it('allows only the signed-in owner to read and write reminder preferences', async () => {
    const owner = testEnvironment.authenticatedContext('user-a').firestore();
    const other = testEnvironment.authenticatedContext('user-b').firestore();
    const guest = testEnvironment.unauthenticatedContext().firestore();
    const preferences = (db) => doc(db, 'users', 'user-a', 'settings', 'preferences');
    const defaults = { reminderDays: 7, reminderMinutes: 630 };

    await assertSucceeds(setDoc(preferences(owner), defaults));
    await assertSucceeds(getDoc(preferences(owner)));
    await assertSucceeds(updateDoc(preferences(owner), { reminderDays: 15 }));
    for (const database of [other, guest]) {
      await assertFails(getDoc(preferences(database)));
      await assertFails(setDoc(preferences(database), defaults));
    }
  });

  it('rejects invalid or unexpected reminder preference fields', async () => {
    const owner = testEnvironment.authenticatedContext('user-a').firestore();
    const reference = doc(owner, 'users', 'user-a', 'settings', 'preferences');

    for (const data of [
      { reminderDays: 7 },
      { reminderDays: 2, reminderMinutes: 630 },
      { reminderDays: 7, reminderMinutes: -1 },
      { reminderDays: 7, reminderMinutes: 1440 },
      { reminderDays: 7, reminderMinutes: 9.5 },
      { reminderDays: 7, reminderMinutes: 630, notificationsEnabled: true },
    ]) {
      await assertFails(setDoc(reference, data));
    }
  });

  it('protects device tokens and supports moving a known token to the signed-in account', async () => {
    const owner = testEnvironment.authenticatedContext('user-a').firestore();
    const other = testEnvironment.authenticatedContext('user-b').firestore();
    const guest = testEnvironment.unauthenticatedContext().firestore();
    const ref = db => doc(db, 'reminderDevices', 'device-1');
    const data = uid => ({uid, token: 'private-device-token', timeZone: 'America/Los_Angeles', updatedAt: serverTimestamp()});
    await assertSucceeds(setDoc(ref(owner), data('user-a')));
    await assertSucceeds(getDoc(ref(owner)));
    await assertFails(getDoc(ref(other)));
    await assertFails(getDoc(ref(guest)));
    await assertFails(setDoc(ref(other), data('user-a')));
    await assertFails(setDoc(ref(guest), data('user-a')));
    await assertFails(deleteDoc(ref(other)));
    await assertSucceeds(setDoc(ref(other), data('user-b')));
    await assertFails(getDoc(ref(owner)));
    await assertSucceeds(deleteDoc(ref(other)));
  });

  it('rejects invalid registration fields and client access to delivery records', async () => {
    const db = testEnvironment.authenticatedContext('user-a').firestore();
    const base = {uid: 'user-a', token: 'device-token', timeZone: 'UTC', updatedAt: serverTimestamp()};
    for (const change of [{token: ''}, {timeZone: ''}, {extra: true}, {updatedAt: Timestamp.fromMillis(0)}]) {
      await assertFails(setDoc(doc(db, 'reminderDevices', 'bad'), {...base, ...change}));
    }
    await assertFails(setDoc(doc(db, 'reminderDeliveries', 'fake'), {status: 'sent'}));
    await assertFails(getDoc(doc(db, 'reminderDeliveries', 'fake')));
  });
});
