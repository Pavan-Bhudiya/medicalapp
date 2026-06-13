const PaymentTransaction = require('../models/PaymentTransaction');
const { v4: uuidv4 } = require('uuid'); 

// Initiate payment (with idempotency)
exports.initiatePayment = async (req, res) => {
  try {
    const { pharmacyId, medicationName, amount, paymentMethod } = req.body;
    const idempotencyKey = req.headers['idempotency-key'] || uuidv4();
    
    // Check if already processed
    const existing = await PaymentTransaction.findOne({ idempotencyKey });
    if (existing) {
      return res.status(409).json({ message: 'Duplicate request', transaction: existing });
    }
    
    const transaction = await PaymentTransaction.create({
      userId: req.user.id,
      pharmacyId,
      medicationName,
      amount,
      paymentMethod,
      idempotencyKey,
      status: 'pending'
    });
    
    // Simulate payment processing (queue job)
    const agenda = require('../services/queueService');
    await agenda.now('process payment', { transactionId: transaction._id });
    
    res.status(202).json({ transactionId: transaction._id, message: 'Payment processing' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Get user's payment history
exports.getPaymentHistory = async (req, res) => {
  try {
    const transactions = await PaymentTransaction.find({ userId: req.user.id });
    res.json(transactions);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};