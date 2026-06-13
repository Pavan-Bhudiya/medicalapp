const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const { getEmergencyContacts, addEmergencyContact, deleteEmergencyContact } = require('../controllers/emergencyController');

router.use(protect);
router.get('/', getEmergencyContacts);
router.post('/', addEmergencyContact);
router.delete('/:id', deleteEmergencyContact);

module.exports = router;