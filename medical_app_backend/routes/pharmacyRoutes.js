const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const { getPharmacies, getPreferredPharmacy, setPreferredPharmacy } = require('../controllers/pharmacyController');

router.use(protect);
router.get('/', getPharmacies);
router.get('/preferred', getPreferredPharmacy);
router.post('/preferred', setPreferredPharmacy);

module.exports = router;