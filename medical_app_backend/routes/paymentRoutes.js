const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const { initiatePayment, getPaymentHistory } = require('../controllers/paymentController');
const { idempotent } = require('../middleware/idempotency');

router.use(protect);
router.post('/', idempotent, initiatePayment);
router.get('/history', getPaymentHistory);

module.exports = router;