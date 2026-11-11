import {test} from 'node:test';
import assert from 'node:assert/strict';
import {planReminder} from '../reminder-plan.js';

const subscription = {
  serviceName: 'Netflix', status: 'active', amountMinor: 1599, currencyCode: 'USD',
  billingCycle: 'monthly',
  nextPayment: new Date('2026-11-20T08:00:00Z'), trialEnds: null, reminderDays: 3,
};
const preferences = {reminderMinutes: 630};
const plan = (time, data = {}, settings = preferences, zone = 'America/Los_Angeles') =>
  planReminder({...subscription, ...data}, settings, zone, new Date(time));

test('uses local reminder day and time, not UTC or scheduler time zone', () => {
  assert.equal(plan('2026-11-17T18:29:00Z'), null);
  assert.equal(plan('2026-11-16T23:59:00Z'), null);
  assert.equal(plan('2026-11-17T18:30:00Z').dueDate, '2026-11-20');
  assert.equal(plan('2026-11-17T18:30:00Z').type, 'bill');
});

test('catches up a missed check but does not reuse the previous payment date', () => {
  assert.ok(plan('2026-11-18T12:00:00Z'));
  assert.ok(plan('2026-11-20T22:00:00Z'));
  assert.equal(plan('2026-11-21T08:00:00Z'), null);
});

test('combines trial and first-payment reminder into one message', () => {
  const result = plan('2026-11-17T18:30:00Z', {trialEnds: subscription.nextPayment});
  assert.equal(result.type, 'trial');
  assert.match(result.body, /trial ends/);
  assert.match(result.body, /USD 15.99/);
});

test('historical trial dates do not turn later renewals into trial reminders', () => {
  assert.equal(plan('2026-11-17T18:30:00Z', {
    trialEnds: new Date('2026-10-20T07:00:00Z'),
  }).type, 'bill');
});

test('zero-day reminders wait for the chosen time on the payment day', () => {
  assert.equal(plan('2026-11-20T18:29:00Z', {reminderDays: 0}), null);
  assert.ok(plan('2026-11-20T18:30:00Z', {reminderDays: 0}));
});

test('calendar-day subtraction stays correct across daylight saving', () => {
  const data = {nextPayment: new Date('2026-03-10T07:00:00Z')};
  assert.equal(plan('2026-03-07T18:29:00Z', data), null);
  assert.ok(plan('2026-03-07T18:30:00Z', data));
});

test('missing settings use 9 AM; inactive and malformed records are skipped', () => {
  assert.ok(plan('2026-11-17T17:00:00Z', {}, {}));
  for (const data of [{status: 'paused'}, {reminderDays: -1}, {reminderDays: 1.5},
    {nextPayment: null}, {nextPayment: {toDate: 'invalid'}}, {amountMinor: 0},
    {billingCycle: 'custom'}]) {
    assert.equal(plan('2026-11-17T18:30:00Z', data), null);
  }
  assert.equal(plan('2026-11-17T18:30:00Z', {}, preferences, 'Bad/TimeZone'), null);
});
