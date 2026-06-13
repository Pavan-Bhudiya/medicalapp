const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const { getAdvancedReport, downloadPdfReport } = require('../controllers/reportController');

router.use(protect);
router.get('/:userId', getAdvancedReport);
router.get('/:userId/pdf', downloadPdfReport);

module.exports = router;