const Activity = require('../models/Activity');

// Add activity for logged-in user
exports.addActivity = async (req, res) => {
  try {
    const { type, duration, intensity, caloriesBurned } = req.body;
    const activity = await Activity.create({
      userId: req.user.id, // from auth middleware
      type,
      duration,
      intensity,
      caloriesBurned
    });
    res.status(201).json(activity);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Get activities of logged-in user (or own patients if doctor)
exports.getUserActivities = async (req, res) => {
  try {
    // Only allow user to see their own activities unless doctor accessing patient's
    let targetUserId = req.params.userId;
    if (req.user.role === 'patient') {
      targetUserId = req.user.id;
    }
    // Optional: if doctor, verify doctor-patient relationship
    const activities = await Activity.find({ userId: targetUserId });
    res.json(activities);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};