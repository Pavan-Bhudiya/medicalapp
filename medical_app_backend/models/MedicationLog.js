const mongoose = require('mongoose');

const medicationLogSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },

  medicationName: String,
  dosageTaken: String,

  date: {
    type: Date,
    default: Date.now
  }

}, { timestamps: true });

module.exports = mongoose.model('MedicationLog', medicationLogSchema);