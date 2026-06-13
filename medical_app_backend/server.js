require("dotenv").config();
const express = require("express");
const mongoose = require("mongoose");
const cors = require("cors");
const { limiter, authLimiter } = require("./middleware/rateLimiter");
const agenda = require("./services/queueService");

// Import routes
const authRoutes = require("./routes/authRoutes");
const activityRoutes = require("./routes/activityRoutes");
const glucoseRoutes = require("./routes/glucoseRoutes");
const mealRoutes = require("./routes/mealRoutes");
const medicationRoutes = require("./routes/medicationRoutes");
const doctorRoutes = require("./routes/doctorRoutes");
const prescriptionRoutes = require("./routes/prescriptionRoutes");
const pharmacyRoutes = require("./routes/pharmacyRoutes");
const reportRoutes = require("./routes/reportRoutes");
const alertRoutes = require("./routes/alertRoutes");
const emergencyRoutes = require("./routes/emergencyRoutes");
const paymentRoutes = require("./routes/paymentRoutes");
const userRoutes = require("./routes/userRoutes");

const app = express();

// Middleware
app.use(cors());
app.use(express.json({ limit: "50mb" }));
app.use(express.urlencoded({ limit: "50mb", extended: true }));
app.use(limiter);

// Auth routes with stricter limiter
app.use("/api/auth", authLimiter, authRoutes);

// API routes
app.use("/api/activities", activityRoutes);
app.use("/api/glucose", glucoseRoutes);
app.use("/api/meals", mealRoutes);
app.use("/api/medications", medicationRoutes);
app.use("/api/doctors", doctorRoutes);
app.use("/api/prescriptions", prescriptionRoutes);
app.use("/api/pharmacies", pharmacyRoutes);
app.use("/api/reports", reportRoutes);
app.use("/api/alerts", alertRoutes);
app.use("/api/emergency", emergencyRoutes);
app.use("/api/payments", paymentRoutes);
app.use("/api/users", userRoutes);

// MongoDB connection
mongoose
  .connect(process.env.MONGO_URI)
  .then(async () => {
    console.log("MongoDB connected");
    await agenda.start(); // start background jobs
    app.listen(process.env.PORT, () =>
      console.log(`Server running on port ${process.env.PORT}`),
    );
  })
  .catch((err) => console.error(err));
