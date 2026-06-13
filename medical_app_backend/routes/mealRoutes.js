const express = require("express");
const router = express.Router();
const { protect } = require("../middleware/authMiddleware");

const {
  addMeal,
  getUserMeals,
  analyzeMeal,
} = require("../controllers/mealController");

router.use(protect);

router.post("/", addMeal);
router.post("/analyze", analyzeMeal);
router.get("/:userId", getUserMeals);

module.exports = router;
