const mongoose = require('mongoose');

const glucoseSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  level: { type: Number, required: true },
  type: { type: String, enum: ['fasting', 'after_meal', 'random'], default: 'random' },
  notes: String
}, { timestamps: true });

module.exports = mongoose.model('Glucose', glucoseSchema);