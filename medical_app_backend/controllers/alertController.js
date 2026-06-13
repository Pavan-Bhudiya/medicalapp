const Alert = require('../models/Alert');

// Get user alerts (with pagination)
exports.getUserAlerts = async (req, res) => {
  try {
    let targetUserId = req.params.userId;
    if (req.user.role === 'patient') targetUserId = req.user.id;
    const alerts = await Alert.find({ userId: targetUserId }).sort({ createdAt: -1 });
    res.json(alerts);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Mark alert as read
exports.markAlertRead = async (req, res) => {
  try {
    const alert = await Alert.findById(req.params.id);
    if (alert.userId.toString() !== req.user.id) return res.status(403).json({ message: 'Not authorized' });
    alert.isRead = true;
    await alert.save();
    res.json(alert);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};