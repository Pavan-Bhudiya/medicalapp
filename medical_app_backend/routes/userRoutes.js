const express = require("express");
const router = express.Router();
const { protect } = require("../middleware/authMiddleware"); // you need to implement this middleware
const {
  getMe,
  updateProfile,
  searchPatients,
  assignDoctor,
  getDoctors,
  getMyPatients,
} = require("../controllers/userController");

router.use(protect); // all routes below require authentication

router.get("/me", getMe);
router.put("/me", updateProfile);
router.get("/search", searchPatients);
router.post("/assign-doctor", assignDoctor);
router.get("/doctors", getDoctors);
router.get("/my-patients", getMyPatients);

module.exports = router;
