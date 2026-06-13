const mongoose = require('mongoose');

const pharmacySchema = new mongoose.Schema({
  name: { type: String, required: true },
  phone: { type: String, required: true },
  whatsapp: String,
  location: { type: String, required: true },
  address: String,
  coordinates: { lat: Number, lng: Number }, // for nearby search
  isActive: { type: Boolean, default: true }
}, { timestamps: true });

module.exports = mongoose.model('Pharmacy', pharmacySchema);