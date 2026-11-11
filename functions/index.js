import {initializeApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {getMessaging} from 'firebase-admin/messaging';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {info} from 'firebase-functions/logger';
import {sendReminders} from './send-reminders.js';

initializeApp();

export const sendBillReminders = onSchedule({
  schedule: 'every 5 minutes',
  region: 'us-central1',
  timeZone: 'UTC',
  minInstances: 0,
  maxInstances: 1,
  concurrency: 1,
  memory: '256MiB',
  cpu: 'gcf_gen1',
  timeoutSeconds: 120,
  retryCount: 1,
}, async () => {
  info('Reminder check completed', await sendReminders({
    db: getFirestore(), messaging: getMessaging(),
  }));
});
