const express = require('express');
const router = express.Router();
const { protect, authorize } = require('../middleware/authMiddleware');
const {
  assignPatient,
  getDoctorPatients,
  getPatientDoctor
} = require('../controllers/doctorController');

// All routes require authentication
router.use(protect);

// Only doctors can assign patients
router.post('/assign', authorize('doctor'), assignPatient);
router.get('/:doctorId/patients', authorize('doctor'), getDoctorPatients);
router.get('/patient/:patientId/doctor', getPatientDoctor); // patients can see their own doctor

module.exports = router;