const Agenda = require('agenda');
const mongoose = require('mongoose');
const PaymentTransaction = require('../models/PaymentTransaction');
const Alert = require('../models/Alert');

const agenda = new Agenda({
  db: { address: process.env.MONGO_URI, collection: 'agendaJobs' },
  processEvery: '10 seconds'
});

// Payment processing job with retry logic
agenda.define('process payment', async (job) => {
  const { transactionId } = job.attrs.data;
  const transaction = await PaymentTransaction.findById(transactionId);
  if (!transaction) return;
  if (transaction.status !== 'pending') return;
  
  try {
    // Simulate payment gateway call
    const success = Math.random() > 0.2; // 80% success for demo
    if (success) {
      transaction.status = 'completed';
      transaction.transactionId = `TXN_${Date.now()}`;
      await transaction.save();
    } else {
      throw new Error('Payment gateway failed');
    }
  } catch (error) {
    transaction.retryCount += 1;
    if (transaction.retryCount < 3) {
      // Retry after exponential backoff: 1min, 5min, 15min
      const delays = [60000, 300000, 900000];
      await agenda.schedule(new Date(Date.now() + delays[transaction.retryCount - 1]), 'process payment', { transactionId });
      transaction.status = 'pending';
    } else {
      transaction.status = 'failed';
    }
    await transaction.save();
  }
});

// Emergency alert job (trigger call/SMS webhook)
agenda.define('emergency alert', async (job) => {
  const { userId, message } = job.attrs.data;
  // In real app, call Twilio API or send push notification
  console.log(`EMERGENCY ALERT for user ${userId}: ${message}`);
  // Also create an alert in DB
  await Alert.create({ userId, type: 'general', message, severity: 'high' });
});

// Report generation job (background)
agenda.define('generate report', async (job) => {
  const { userId, reportType, email } = job.attrs.data;
  // Generate PDF and email or store
  console.log(`Generating ${reportType} report for ${userId}`);
});

agenda.on('ready', () => console.log('Agenda started'));
agenda.on('error', (err) => console.error('Agenda error:', err));

module.exports = agenda;