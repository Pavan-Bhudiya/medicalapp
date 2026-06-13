const mongoose = require('mongoose');

const activitySchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  type: { type: String, required: true }, // walk, run, gym
  duration: { type: Number, required: true }, // minutes
  intensity: { type: String, enum: ['low', 'medium', 'high'], default: 'medium' },
  caloriesBurned: Number
}, { timestamps: true });

module.exports = mongoose.model('Activity', activitySchema);