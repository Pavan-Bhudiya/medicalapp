const Pharmacy = require('../models/Pharmacy');
const User = require('../models/User');

// Get all pharmacies (any authenticated user)
exports.getPharmacies = async (req, res) => {
  try {
    const pharmacies = await Pharmacy.find({ isActive: true });
    res.json(pharmacies);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Get user's preferred pharmacy (for ordering assistance)
exports.getPreferredPharmacy = async (req, res) => {
  try {
    const user = await User.findById(req.user.id).select('preferredPharmacy');
    if (!user.preferredPharmacy) return res.json(null);
    const pharmacy = await Pharmacy.findById(user.preferredPharmacy);
    res.json(pharmacy);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Set preferred pharmacy
exports.setPreferredPharmacy = async (req, res) => {
  try {
    const { pharmacyId } = req.body;
    await User.findByIdAndUpdate(req.user.id, { preferredPharmacy: pharmacyId });
    res.json({ message: 'Preferred pharmacy updated' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};