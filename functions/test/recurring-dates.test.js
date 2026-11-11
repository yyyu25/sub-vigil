import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {planReminder} from '../reminder-plan.js';

const cases = JSON.parse(readFileSync(new URL('./fixtures/recurring-dates.json', import.meta.url)));
const base = {
  serviceName: 'Renewal', status: 'active', amountMinor: 349, currencyCode: 'USD',
  billingCycle: 'monthly', trialEnds: null, reminderDays: 1,
  nextPayment: new Date('2026-10-12T07:00:00Z'),
};

for (const sample of cases) {
  test(`renewal date matches Flutter: ${sample.name}`, () => {
    const result = planReminder({
      ...base, nextPayment: new Date(`${sample.anchor}T00:00:00Z`),
      billingCycle: sample.cycle, reminderDays: 365,
    }, {reminderMinutes: 0}, 'UTC', new Date(`${sample.today}T12:00:00Z`));
    assert.equal(result?.dueDate, sample.expected);
  });
}

test('a rolled renewal waits for the configured reminder time', () => {
  const settings = {reminderMinutes: 630};
  assert.equal(planReminder(base, settings, 'America/Los_Angeles', new Date('2026-11-11T18:29:00Z')), null);
  assert.equal(planReminder(base, settings, 'America/Los_Angeles', new Date('2026-11-11T18:30:00Z')).dueDate, '2026-11-12');
});

test('renewal day and zero-day reminders follow the registered device time zone', () => {
  const subscription = {...base, reminderDays: 0};
  const now = new Date('2026-11-12T07:59:00Z');
  assert.equal(planReminder(subscription, {reminderMinutes: 0}, 'America/Los_Angeles', now), null);
  assert.equal(planReminder(subscription, {reminderMinutes: 0}, 'Asia/Tokyo', now).dueDate, '2026-11-12');
});

test('expired trials become ordinary renewal notices without editing their anchor', () => {
  const subscription = {...base, trialEnds: base.nextPayment};
  const result = planReminder(subscription, {reminderMinutes: 540}, 'America/Los_Angeles', new Date('2026-11-11T18:00:00Z'));
  assert.equal(result.type, 'bill');
  assert.equal(result.dueDate, '2026-11-12');
  assert.doesNotMatch(result.body, /trial ends/);
  assert.equal(subscription.nextPayment.toISOString(), '2026-10-12T07:00:00.000Z');
});
