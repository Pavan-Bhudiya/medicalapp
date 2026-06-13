const User = require("../models/User");
const DoctorPatient = require("../models/DoctorPatient");
const alertService = require("../services/alertService");

// Link patient to doctor (both are Users)
exports.assignPatient = async (req, res) => {
  try {
    const { doctorId, patientId, patientEmail } = req.body;

    // Verify doctor exists and has role 'doctor'
    const doctor = await User.findOne({ _id: doctorId, role: "doctor" });
    if (!doctor) return res.status(404).json({ message: "Doctor not found" });

    // Resolve patient: accept ObjectId or email
    let patient;
    if (patientEmail) {
      patient = await User.findOne({
        email: patientEmail.toLowerCase(),
        role: "patient",
      });
    } else if (patientId) {
      patient = await User.findOne({ _id: patientId, role: "patient" });
    }
    if (!patient) return res.status(404).json({ message: "Patient not found" });

    // A patient can only be assigned to one doctor at a time
    const existing = await DoctorPatient.findOne({ patientId: patient._id }).populate(
      "doctorId",
      "name",
    );
    if (existing) {
      if (!existing.doctorId) {
        await DoctorPatient.deleteOne({ _id: existing._id });
      } else if (existing.doctorId._id.toString() === doctorId.toString()) {
        return res
          .status(400)
          .json({ message: "Patient already assigned to you" });
      } else {
        return res.status(400).json({
          message: `Patient is already assigned to Dr. ${existing.doctorId.name}`,
        });
      }
    }

    const link = await DoctorPatient.create({
      doctorId,
      patientId: patient._id,
    });

    // Send notification to patient
    await alertService.createAlert({
      userId: patient._id,
      type: "general",
      message: `Dr. ${doctor.name} has been assigned as your healthcare provider.`,
      severity: "low",
      metadata: { doctorId },
    });

    res.status(201).json(link);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Get all patients of a doctor (by doctorId)
exports.getDoctorPatients = async (req, res) => {
  try {
    const { doctorId } = req.params;
    const assignments = await DoctorPatient.find({ doctorId }).populate(
      "patientId",
      "-password",
    );
    const patients = assignments.map((a) => a.patientId);
    res.json(patients);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// (Optional) Get doctor for a patient
exports.getPatientDoctor = async (req, res) => {
  try {
    const { patientId } = req.params;
    const assignment = await DoctorPatient.findOne({ patientId }).populate(
      "doctorId",
      "-password",
    );
    if (!assignment)
      return res.status(404).json({ message: "No doctor assigned" });
    res.json(assignment.doctorId);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
