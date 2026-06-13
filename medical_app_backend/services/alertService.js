const Alert = require("../models/Alert");
const User = require("../models/User");
const nodemailer = require("nodemailer");

const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: { user: process.env.EMAIL_USER, pass: process.env.EMAIL_PASS },
});

const sendEmail = async (to, subject, html) => {
  try {
    await transporter.sendMail({
      from: '"DiabeTrack Care" <' + process.env.EMAIL_USER + ">",
      to,
      subject,
      html,
    });
  } catch (error) {
    console.error("Email send error:", error);
  }
};

exports.createAlert = async ({
  userId,
  type,
  message,
  severity = "medium",
  metadata = {},
  sendEmailNotify = true,
}) => {
  try {
    const alert = await Alert.create({
      userId,
      type,
      message,
      severity,
      metadata,
    });

    if (sendEmailNotify) {
      const user = await User.findById(userId);
      if (user && user.email) {
        const subject = `New ${type.charAt(0).toUpperCase() + type.slice(1)} Update - DiabeTrack Care`;
        const html = `
          <div style="font-family: sans-serif; padding: 20px; color: #333;">
            <h2 style="color: #7F5AF0;">DiabeTrack Care Notification</h2>
            <p>${message}</p>
            <hr style="border: none; border-top: 1px solid #eee; margin: 20px 0;" />
            <p style="font-size: 12px; color: #777;">You received this because you are a registered user of DiabeTrack Care.</p>
          </div>
        `;
        await sendEmail(user.email, subject, html);
      }
    }
    return alert;
  } catch (error) {
    console.error("Alert creation error:", error);
  }
};

// Check glucose and create alert if needed
exports.checkGlucose = async (userId, glucoseLevel) => {
  let severity = null;
  let message = null;

  if (glucoseLevel < 70) {
    severity = "high";
    message = `Critical low glucose: ${glucoseLevel} mg/dL. Take immediate action.`;
  } else if (glucoseLevel > 180) {
    severity = "high";
    message = `High glucose: ${glucoseLevel} mg/dL. Check insulin/medication.`;
  } else if (glucoseLevel < 80) {
    severity = "medium";
    message = `Low glucose: ${glucoseLevel} mg/dL. Consider a snack.`;
  } else if (glucoseLevel > 140) {
    severity = "low";
    message = `Elevated glucose: ${glucoseLevel} mg/dL. Monitor closely.`;
  }

  if (severity && message) {
    await exports.createAlert({
      userId,
      type: "glucose",
      message,
      severity,
      metadata: { glucoseLevel },
    });

    // Optionally trigger emergency contact (if severity 'high')
    if (severity === "high") {
      // Queue a job for emergency alert (using Agenda)
      const agenda = require("./queueService");
      await agenda.now("emergency alert", { userId, message });
    }
  }
};
