const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');

const {
  addMedication,
  getUserMedications,
  updateMedicationStatus
} = require('../controllers/medicationController');

router.use(protect);

router.post('/', addMedication);
router.get('/:userId', getUserMedications);
router.put('/:id', updateMedicationStatus);

module.exports = router;
