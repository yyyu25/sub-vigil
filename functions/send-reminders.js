import {createHash} from 'node:crypto';
import {Timestamp} from 'firebase-admin/firestore';
import {planReminder} from './reminder-plan.js';

const invalidTokenCodes = new Set([
  'messaging/registration-token-not-registered', 'messaging/invalid-registration-token',
]);

export async function sendReminders({db, messaging, now = new Date()}) {
  const devices = await db.collection('reminderDevices').get();
  const users = new Map();
  const counts = {sent: 0, skipped: 0, failed: 0};
  for (const device of devices.docs) {
    const registration = device.data();
    const {uid, token, timeZone} = registration;
    if (typeof uid !== 'string' || !uid || !token || !timeZone) continue;
    try {
      if (!users.has(uid)) {
        const [preferences, subscriptions] = await Promise.all([
          db.doc(`users/${uid}/settings/preferences`).get(),
          db.collection(`users/${uid}/subscriptions`).where('status', '==', 'active').get(),
        ]);
        users.set(uid, {preferences: preferences.data(), subscriptions: subscriptions.docs});
      }
      const user = users.get(uid);
      for (const subscription of user.subscriptions) {
        const plan = planReminder(subscription.data(), user.preferences, timeZone, now);
        if (!plan) continue;
        const key = createHash('sha256').update(
          [uid, device.id, subscription.id, plan.dueDate].join('\0'),
        ).digest('hex');
        const delivery = db.doc(`reminderDeliveries/${key}`);
        const claimed = await db.runTransaction(async transaction => {
          const previous = (await transaction.get(delivery)).data();
          if (previous?.status === 'sent' ||
              previous?.leaseUntil?.toMillis() > now.getTime()) return false;
          transaction.set(delivery, {
            status: 'sending', uid, subscriptionId: subscription.id,
            dueDate: plan.dueDate, type: plan.type,
            leaseUntil: Timestamp.fromMillis(now.getTime() + 10 * 60 * 1000),
          });
          return true;
        });
        if (!claimed) { counts.skipped++; continue; }
        try {
          // Recheck edits, deletion and sign-out before sending, rather than
          // relying on a long-lived per-subscription scheduled task.
          const [latestDevice, latestSubscription, latestPreferences] = await Promise.all([
            device.ref.get(), subscription.ref.get(),
            db.doc(`users/${uid}/settings/preferences`).get(),
          ]);
          const latestPlan = latestSubscription.exists && planReminder(
            latestSubscription.data(), latestPreferences.data(), timeZone, now,
          );
          if (latestDevice.data()?.uid !== uid || !latestPlan ||
              latestPlan.type !== plan.type || latestPlan.dueDate !== plan.dueDate) {
            await delivery.delete();
            counts.skipped++;
            continue;
          }
          await messaging.send({
            token,
            notification: {title: latestPlan.title, body: latestPlan.body},
            data: {uid, subscriptionId: subscription.id, type: latestPlan.type},
            android: {priority: 'high', ttl: 60 * 60 * 1000, notification: {tag: key}},
          });
          await delivery.set({status: 'sent', sentAt: Timestamp.fromDate(now)}, {merge: true});
          counts.sent++;
        } catch (error) {
          if (invalidTokenCodes.has(error.code)) await device.ref.delete();
          await delivery.delete();
          counts.failed++;
        }
      }
    } catch {
      counts.failed++;
    }
  }
  return counts;
}
