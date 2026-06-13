const User = require("../models/User");
const DoctorPatient = require("../models/DoctorPatient");
const bcrypt = require("bcryptjs");

// @desc    Get current user profile
// @route   GET /api/users/me
// @access  Private
exports.getMe = async (req, res) => {
  try {
    // req.user is set by the protect middleware
    const user = await User.findById(req.user.id).select("-password");
    res.json(user);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Update user profile
// @route   PUT /api/users/me
// @access  Private
exports.updateProfile = async (req, res) => {
  try {
    const { name, diabetesType, password } = req.body;
    const user = await User.findById(req.user.id);

    if (!user) {
      return res.status(404).json({ message: "User not found" });
    }

    if (name) user.name = name;
    if (diabetesType) user.diabetesType = diabetesType;
    if (password) {
      user.password = await bcrypt.hash(password, 10);
    }

    await user.save();
    res.json({
      message: "Profile updated successfully",
      user: user.toObject({ getters: true, versionKey: false }),
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Search for patients by name
// @route   GET /api/users/search
// @access  Private (doctors)
exports.searchPatients = async (req, res) => {
  try {
    if (req.user.role !== "doctor") {
      return res
        .status(403)
        .json({ message: "Only doctors can search for patients" });
    }

    const { query } = req.query;
    const trimmed = (query || "").trim();
    if (trimmed.length < 2) {
      return res.json([]);
    }

    const patients = await User.find({
      role: "patient",
      name: { $regex: trimmed, $options: "i" },
    })
      .select("name email diabetesType createdAt")
      .limit(20);

    const patientIds = patients.map((p) => p._id);
    const assignments = await DoctorPatient.find({
      patientId: { $in: patientIds },
    }).populate("doctorId", "name");

    const assignmentByPatient = {};
    for (const assignment of assignments) {
      const doctor = assignment.doctorId;
      if (!doctor) continue;
      assignmentByPatient[assignment.patientId.toString()] = {
        doctorId: doctor._id,
        doctorName: doctor.name,
      };
    }

    const results = patients.map((patient) => {
      const assigned = assignmentByPatient[patient._id.toString()];
      return {
        _id: patient._id,
        name: patient.name,
        email: patient.email,
        diabetesType: patient.diabetesType,
        createdAt: patient.createdAt,
        isAssigned: !!assigned,
        assignedDoctorId: assigned?.doctorId ?? null,
        assignedDoctorName: assigned?.doctorName ?? null,
      };
    });

    res.json(results);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Assign a doctor to a patient
// @route   POST /api/users/assign-doctor
// @access  Private (only patients)
exports.assignDoctor = async (req, res) => {
  try {
    const { doctorId } = req.body;
    const patient = await User.findById(req.user.id);

    if (!patient) {
      return res.status(404).json({ message: "Patient not found" });
    }

    if (patient.role !== "patient") {
      return res
        .status(403)
        .json({ message: "Only patients can assign a doctor" });
    }

    const doctor = await User.findById(doctorId);
    if (!doctor || doctor.role !== "doctor") {
      return res.status(404).json({ message: "Doctor not found" });
    }

    patient.assignedDoctorId = doctorId;
    await patient.save();

    res.json({
      message: "Doctor assigned successfully",
      assignedDoctorId: doctorId,
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Get all doctors (for patients to choose from)
// @route   GET /api/users/doctors
// @access  Private
exports.getDoctors = async (req, res) => {
  try {
    const doctors = await User.find({ role: "doctor" }).select(
      "name email _id",
    );
    res.json(doctors);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Get all patients assigned to a doctor
// @route   GET /api/users/my-patients
// @access  Private (only doctors)
exports.getMyPatients = async (req, res) => {
  try {
    const doctor = await User.findById(req.user.id);
    if (!doctor || doctor.role !== "doctor") {
      return res.status(403).json({
        message: "Access denied. Only doctors can view their patients.",
      });
    }

    const patients = await User.find({ assignedDoctorId: doctor._id }).select(
      "name email diabetesType createdAt",
    );
    res.json(patients);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
