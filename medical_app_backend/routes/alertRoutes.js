const express = require("express");
const router = express.Router();
const { protect } = require("../middleware/authMiddleware");
const {
  getUserAlerts,
  markAlertRead,
} = require("../controllers/alertController");

router.use(protect);

router.get("/:userId", getUserAlerts);
router.put("/:id/read", markAlertRead);

module.exports = router;
