const express = require('express');
const router = express.Router();
const { protect, authorize } = require('../middleware/authMiddleware');
const { createUpdate, getUserUpdates, markSeen } = require('../controllers/prescriptionController');

router.use(protect);
router.post('/', authorize('doctor'), createUpdate);
router.get('/:userId', getUserUpdates);
router.put('/:id/view', markSeen);

module.exports = router;