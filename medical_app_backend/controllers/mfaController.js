const User = require('../models/User');
const nodemailer = require('nodemailer');
const jwt = require('jsonwebtoken');

// Configure email transporter (use your email service)
const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: { user: process.env.EMAIL_USER, pass: process.env.EMAIL_PASS }
});

// Generate random 6-digit code
const generateCode = () => Math.floor(100000 + Math.random() * 900000).toString();

// Send email with code
const sendMfaCode = async (email, code) => {
  await transporter.sendMail({
    to: email,
    subject: 'DiabeTrack Care MFA Code',
    html: `<p>Your verification code is: <b>${code}</b></p><p>It expires in 10 minutes.</p>`
  });
};

// Enable MFA (send code)
exports.enableMfa = async (req, res) => {
  try {
    const user = await User.findById(req.user.id);
    if (!user) return res.status(404).json({ message: 'User not found' });
    const code = generateCode();
    user.mfaTempCode = code;
    user.mfaCodeExpires = new Date(Date.now() + 10*60*1000);
    await user.save();
    await sendMfaCode(user.email, code);
    res.json({ message: 'Verification code sent to your email' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Verify code and enable MFA
exports.verifyEnableMfa = async (req, res) => {
  try {
    const { code } = req.body;
    const user = await User.findById(req.user.id);
    if (!user) return res.status(404).json({ message: 'User not found' });
    if (user.mfaTempCode !== code || user.mfaCodeExpires < new Date()) {
      return res.status(400).json({ message: 'Invalid or expired code' });
    }
    user.mfaEnabled = true;
    user.mfaTempCode = null;
    user.mfaCodeExpires = null;
    await user.save();
    res.json({ message: 'MFA enabled successfully' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Disable MFA
exports.disableMfa = async (req, res) => {
  try {
    const user = await User.findById(req.user.id);
    user.mfaEnabled = false;
    await user.save();
    res.json({ message: 'MFA disabled' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Get MFA status
exports.getMfaStatus = async (req, res) => {
  try {
    const user = await User.findById(req.user.id);
    res.json({ enabled: user.mfaEnabled });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};