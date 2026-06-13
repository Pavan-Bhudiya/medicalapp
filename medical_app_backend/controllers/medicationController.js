const Medication = require('../models/Medication');

// Add medication for the logged-in user
exports.addMedication = async (req, res) => {
  try {
    const { name, dosage, scheduleTime } = req.body;
    const med = await Medication.create({
      userId: req.user.id,
      name,
      dosage,
      scheduleTime,
      status: 'pending',
    });
    res.status(201).json(med);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Get medications — patients see their own, doctors see the specified patient
exports.getUserMedications = async (req, res) => {
  try {
    const targetUserId =
      req.user.role === 'patient' ? req.user.id : req.params.userId;
    const meds = await Medication.find({ userId: targetUserId }).sort({ createdAt: -1 });
    res.json(meds);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Update status (taken / missed / pending)
exports.updateMedicationStatus = async (req, res) => {
  try {
    const med = await Medication.findById(req.params.id);
    if (!med) return res.status(404).json({ message: 'Medication not found' });

    // Only the owning patient or a doctor may update
    if (
      req.user.role === 'patient' &&
      med.userId.toString() !== req.user.id
    ) {
      return res.status(403).json({ message: 'Not authorized' });
    }

    const updated = await Medication.findByIdAndUpdate(
      req.params.id,
      { status: req.body.status },
      { new: true }
    );
    res.json(updated);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
