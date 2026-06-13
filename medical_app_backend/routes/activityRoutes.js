const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const {
  addActivity,
  getUserActivities
} = require('../controllers/activityController');

router.use(protect); // protect all routes
router.post('/', addActivity);
router.get('/:userId', getUserActivities);

module.exports = router;