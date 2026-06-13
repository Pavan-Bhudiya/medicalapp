const mongoose = require("mongoose");

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true },
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
    },
    password: { type: String, required: true },

    // MFA fields
    mfaEnabled: { type: Boolean, default: false },
    mfaCode: { type: String },
    mfaExpires: { type: Date },
    // Temp codes used during login MFA flow and MFA enable flow
    mfaTempCode: { type: String },
    mfaCodeExpires: { type: Date },

    diabetesType: {
      type: String,
      enum: ["type1", "type2", "none"],
      default: "none",
    },
    role: {
      type: String,
      enum: ["patient", "doctor"],
      default: "patient",
    },
    assignedDoctorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      default: null,
    },
    preferredPharmacy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Pharmacy",
      default: null,
    },
  },
  { timestamps: true },
);

userSchema.index({ role: 1 });
userSchema.index({ assignedDoctorId: 1 });

module.exports = mongoose.model("User", userSchema);
