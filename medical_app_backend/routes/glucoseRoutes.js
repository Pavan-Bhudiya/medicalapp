const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const {
  addGlucose,
  getUserGlucose
} = require('../controllers/glucoseController');

router.use(protect); // all routes require login
router.post('/', addGlucose);
router.get('/:userId', getUserGlucose);

module.exports = router;