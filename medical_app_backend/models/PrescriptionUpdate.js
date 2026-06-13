const mongoose = require('mongoose');

const prescriptionUpdateSchema = new mongoose.Schema({
  doctorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true }, // now references User with role doctor
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  medicationName: { type: String, required: true },
  oldDosage: String,
  newDosage: { type: String, required: true },
  note: String,
  status: { type: String, enum: ['pending', 'viewed'], default: 'pending' },
  viewedAt: Date
}, { timestamps: true });

module.exports = mongoose.model('PrescriptionUpdate', prescriptionUpdateSchema);