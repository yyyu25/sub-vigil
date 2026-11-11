import {after, beforeEach, test} from 'node:test';
import assert from 'node:assert/strict';
import {initializeApp, deleteApp} from 'firebase-admin/app';
import {getFirestore, Timestamp} from 'firebase-admin/firestore';
import {sendReminders} from '../send-reminders.js';

const emulator = process.env.FIRESTORE_EMULATOR_HOST;
const app = emulator ? initializeApp({projectId: 'demo-subvigil-rules'}) : null;
const db = app ? getFirestore(app) : null;
const now = new Date('2026-11-17T18:30:00Z');
const initial = {
  serviceName: 'Netflix', status: 'active', amountMinor: 1599, currencyCode: 'USD',
  reminderDays: 3, trialEnds: null,
  nextPayment: Timestamp.fromDate(new Date('2026-11-20T08:00:00Z')),
};
const integration = (name, callback) => test(name, {skip: !emulator}, callback);

beforeEach(async () => {
  if (!db) return;
  for (const name of ['users', 'reminderDevices', 'reminderDeliveries']) {
    await db.recursiveDelete(db.collection(name));
  }
});
after(async () => { if (app) await deleteApp(app); });

async function seed(uid = 'alice', overrides = {}) {
  await db.doc(`users/${uid}/settings/preferences`).set({reminderMinutes: 630});
  await db.doc(`users/${uid}/subscriptions/netflix`).set({...initial, ...overrides});
  await db.doc(`reminderDevices/device-${uid}`).set({
    uid, token: `token-${uid}`, timeZone: 'America/Los_Angeles',
  });
}

integration('sends once per occurrence and targets only the owning device', async () => {
  await seed('alice', {trialEnds: initial.nextPayment});
  await seed('bob', {nextPayment: Timestamp.fromDate(new Date('2026-12-20T08:00:00Z'))});
  const messages = [];
  const messaging = {send: async message => messages.push(message)};
  assert.equal((await sendReminders({db, messaging, now})).sent, 1);
  await db.doc('users/alice/subscriptions/netflix').update({trialEnds: null});
  assert.equal((await sendReminders({db, messaging, now})).sent, 0);
  assert.equal(messages.length, 1);
  assert.equal(messages[0].token, 'token-alice');
  assert.equal(messages[0].data.uid, 'alice');
  assert.equal(messages[0].data.type, 'trial');
});

integration('overlapping checks claim one delivery', async () => {
  await seed();
  let sent = 0;
  const messaging = {send: async () => { sent++; }};
  await Promise.all([sendReminders({db, messaging, now}), sendReminders({db, messaging, now})]);
  assert.equal(sent, 1);
});

integration('an updated nextPayment enables the next cycle, without rewriting the subscription', async () => {
  await seed();
  let sent = 0;
  const messaging = {send: async () => { sent++; }};
  await sendReminders({db, messaging, now});
  const reference = db.doc('users/alice/subscriptions/netflix');
  const next = Timestamp.fromDate(new Date('2026-12-20T08:00:00Z'));
  await reference.update({nextPayment: next});
  await sendReminders({db, messaging, now: new Date('2026-12-17T18:30:00Z')});
  assert.equal(sent, 2);
  assert.ok((await reference.get()).data().nextPayment.isEqual(next));
});

integration('deleted subscriptions and unregistered devices receive nothing', async () => {
  await seed();
  await db.doc('users/alice/subscriptions/netflix').delete();
  await seed('bob');
  await db.doc('reminderDevices/device-bob').delete();
  const messaging = {send: async () => assert.fail('Must not send')};
  assert.equal((await sendReminders({db, messaging, now})).sent, 0);
});

integration('failed sends can retry and invalid tokens are removed', async () => {
  await seed();
  let failing = true;
  const messaging = {send: async () => {
    if (failing) throw Object.assign(new Error('temporary'), {code: 'messaging/server-unavailable'});
  }};
  assert.equal((await sendReminders({db, messaging, now})).failed, 1);
  failing = false;
  assert.equal((await sendReminders({db, messaging, now})).sent, 1);
  await seed('bob');
  const invalid = {send: async () => {
    throw Object.assign(new Error('expired'), {code: 'messaging/registration-token-not-registered'});
  }};
  await sendReminders({db, messaging: invalid, now});
  assert.equal((await db.doc('reminderDevices/device-bob').get()).exists, false);
});
