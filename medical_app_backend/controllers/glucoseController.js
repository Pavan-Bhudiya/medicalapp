const Glucose = require('../models/Glucose');
const { checkGlucose } = require('../services/alertService');

// Add glucose record for logged-in user (or doctor adding on behalf of patient)
exports.addGlucose = async (req, res) => {
  try {
    let { userId, level, type, notes } = req.body;
    
    // If patient adds, force userId to logged-in user
    if (req.user.role === 'patient') {
      userId = req.user.id;
    } else if (req.user.role === 'doctor') {
      // Optionally verify doctor has this patient assigned
      const DoctorPatient = require('../models/DoctorPatient');
      const isAssigned = await DoctorPatient.exists({ doctorId: req.user.id, patientId: userId });
      if (!isAssigned) {
        return res.status(403).json({ message: 'Not authorized to add glucose for this patient' });
      }
    }
    
    const glucose = await Glucose.create({ userId, level, type, notes });
    
    // Trigger alert check in background (don't await)
    checkGlucose(userId, level).catch(err => console.error('Alert check failed:', err));
    
    res.status(201).json(glucose);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Get glucose records – patients see own, doctors see their patients' records
exports.getUserGlucose = async (req, res) => {
  try {
    let targetUserId = req.params.userId;
    
    if (req.user.role === 'patient') {
      targetUserId = req.user.id;
    } else if (req.user.role === 'doctor') {
      const DoctorPatient = require('../models/DoctorPatient');
      const isAssigned = await DoctorPatient.exists({ doctorId: req.user.id, patientId: targetUserId });
      if (!isAssigned) {
        return res.status(403).json({ message: 'Not authorized to view this patient\'s data' });
      }
    }
    
    const records = await Glucose.find({ userId: targetUserId }).sort({ createdAt: -1 });
    res.json(records);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};