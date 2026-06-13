const PrescriptionUpdate = require("../models/PrescriptionUpdate");
const DoctorPatient = require("../models/DoctorPatient");
const alertService = require("../services/alertService");

// Doctor creates update (only doctors)
exports.createUpdate = async (req, res) => {
  try {
    if (req.user.role !== "doctor") {
      return res
        .status(403)
        .json({ message: "Only doctors can create prescription updates" });
    }
    const { userId, medicationName, oldDosage, newDosage, note } = req.body;
    // Verify doctor has this patient
    const isAssigned = await DoctorPatient.exists({
      doctorId: req.user.id,
      patientId: userId,
    });
    if (!isAssigned)
      return res.status(403).json({ message: "Patient not assigned to you" });

    const update = await PrescriptionUpdate.create({
      doctorId: req.user.id,
      userId,
      medicationName,
      oldDosage,
      newDosage,
      note,
    });

    // Send notification to patient
    await alertService.createAlert({
      userId,
      type: "medication",
      message: `Your doctor has updated your prescription for ${medicationName}. New dosage: ${newDosage}.`,
      severity: "medium",
      metadata: { prescriptionId: update._id },
    });

    res.status(201).json(update);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Patient views their updates
exports.getUserUpdates = async (req, res) => {
  try {
    let targetUserId = req.params.userId;
    if (req.user.role === "patient") targetUserId = req.user.id;
    else if (req.user.role === "doctor") {
      const isAssigned = await DoctorPatient.exists({
        doctorId: req.user.id,
        patientId: targetUserId,
      });
      if (!isAssigned)
        return res.status(403).json({ message: "Not authorized" });
    }
    const updates = await PrescriptionUpdate.find({
      userId: targetUserId,
    }).populate("doctorId", "name");
    res.json(updates);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Mark update as viewed (patient)
exports.markSeen = async (req, res) => {
  try {
    const update = await PrescriptionUpdate.findById(req.params.id);
    if (!update) return res.status(404).json({ message: "Not found" });
    if (update.userId.toString() !== req.user.id) {
      return res.status(403).json({ message: "Not authorized" });
    }
    update.status = "viewed";
    update.viewedAt = new Date();
    await update.save();
    res.json(update);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
