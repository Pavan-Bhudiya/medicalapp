const mongoose = require('mongoose');

const doctorPatientSchema = new mongoose.Schema({
  doctorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  patientId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  sinceDate: { type: Date, default: Date.now }
});

// One doctor per patient; no duplicate doctor–patient pairs
doctorPatientSchema.index({ doctorId: 1, patientId: 1 }, { unique: true });
doctorPatientSchema.index({ patientId: 1 }, { unique: true });

module.exports = mongoose.model('DoctorPatient', doctorPatientSchema);