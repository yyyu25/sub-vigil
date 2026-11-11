import {nextPaymentDay} from './payment-dates.js';

const formatters = new Map();

function localDate(date, timeZone) {
  if (!formatters.has(timeZone)) {
    formatters.set(timeZone, new Intl.DateTimeFormat('en-US', {
      timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
      hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
    }));
  }
  const parts = Object.fromEntries(formatters.get(timeZone).formatToParts(date)
    .filter(part => part.type !== 'literal').map(part => [part.type, part.value]));
  return {
    day: Date.UTC(Number(parts.year), Number(parts.month) - 1, Number(parts.day)),
    key: `${parts.year}-${parts.month}-${parts.day}`,
    minutes: Number(parts.hour) * 60 + Number(parts.minute),
  };
}

function asDate(value) {
  const date = typeof value?.toDate === 'function' ? value.toDate() : value;
  return date instanceof Date && Number.isFinite(date.getTime()) ? date : null;
}

// Keep the stored nextPayment as the billing anchor, just like the Flutter UI.
// Calculate the current occurrence without rewriting the subscription.
export function planReminder(subscription, preferences, timeZone, now) {
  const due = asDate(subscription.nextPayment);
  const days = subscription.reminderDays;
  if (subscription.status !== 'active' || !due ||
      !Number.isInteger(days) || days < 0 || days > 365 ||
      !subscription.serviceName || !Number.isInteger(subscription.amountMinor) ||
      subscription.amountMinor <= 0 || subscription.currencyCode !== 'USD') return null;
  try {
    const today = localDate(now, timeZone);
    const anchor = localDate(due, timeZone);
    const paymentDay = nextPaymentDay(anchor.day, subscription.billingCycle, today.day);
    if (paymentDay == null) return null;
    const paymentKey = new Date(paymentDay).toISOString().slice(0, 10);
    const reminderDay = paymentDay - days * 86400000;
    const minutes = Number.isInteger(preferences?.reminderMinutes)
      ? preferences.reminderMinutes : 9 * 60;
    if (minutes < 0 || minutes >= 1440 ||
        today.day < reminderDay ||
        (today.day === reminderDay && today.minutes < minutes)) return null;

    // Catch up for this occurrence; after its payment day, the next occurrence
    // gets its own date and delivery record. Historical trials stay historical.
    const trial = asDate(subscription.trialEnds);
    const isTrial = trial && localDate(trial, timeZone).key === paymentKey;
    const type = isTrial ? 'trial' : 'bill';
    const price = `USD ${(subscription.amountMinor / 100).toFixed(2)}`;
    return {
      type,
      dueDate: paymentKey,
      title: isTrial ? 'Free trial ending soon' : 'Upcoming subscription payment',
      body: isTrial
        ? `${subscription.serviceName}: trial ends ${paymentKey}. Expected first charge: ${price}.`
        : `${subscription.serviceName}: expected payment ${price} on ${paymentKey}.`,
    };
  } catch {
    // Ignore malformed records or an unsupported device time zone.
    return null;
  }
}
