const User = require('../models/User');
const RefreshToken = require('../models/RefreshToken');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const nodemailer = require('nodemailer');


// Configure email transporter (use environment variables)
const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: { user: process.env.EMAIL_USER, pass: process.env.EMAIL_PASS }
});

// Helper: generate tokens (only one definition)
const generateTokens = (userId) => {
  const accessToken = jwt.sign(
    { id: userId },
    process.env.JWT_SECRET || 'fallback_secret_change_me',
    { expiresIn: '15m' }
  );
  const refreshToken = jwt.sign(
    { id: userId },
    process.env.JWT_REFRESH_SECRET || 'fallback_refresh_change_me',
    { expiresIn: '7d' }
  );
  return { accessToken, refreshToken };
};

// Generate random 6-digit code
const generateCode = () => Math.floor(100000 + Math.random() * 900000).toString();

// Helper: send MFA code via email
const sendMfaCode = async (email, code) => {
  await transporter.sendMail({
    to: email,
    subject: 'DiabeTrack Care MFA Code',
    html: `<p>Your verification code is: <b>${code}</b></p><p>It expires in 10 minutes.</p>`
  });
};



exports.register = async (req, res) => {
  try {
    const { name, email, password, diabetesType, role = 'patient' } = req.body;

    // Check if user exists
    const existing = await User.findOne({ email });
    if (existing) return res.status(400).json({ message: 'Email already registered' });

    const hashedPassword = await bcrypt.hash(password, 12);
    const user = await User.create({
      name,
      email,
      password: hashedPassword,
      diabetesType,
      role
    });

    const { accessToken, refreshToken } = generateTokens(user._id);
    
    // Store refresh token in DB
    await RefreshToken.create({ token: refreshToken, userId: user._id });

    res.status(201).json({
      user: { id: user._id, name, email, role, diabetesType },
      accessToken,
      refreshToken
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

exports.login = async (req, res) => {
  try {
    const { email, password } = req.body;
    const user = await User.findOne({ email });
    if (!user) return res.status(400).json({ message: 'Invalid credentials' });
    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) return res.status(400).json({ message: 'Invalid credentials' });
    
    if (user.mfaEnabled) {
      // Generate a temporary token (short-lived) for MFA step
      const tempToken = jwt.sign({ id: user._id, mfaPending: true }, process.env.JWT_SECRET, { expiresIn: '5m' });
      // Send MFA code via email
      const code = Math.floor(100000 + Math.random() * 900000).toString();
      user.mfaTempCode = code;
      user.mfaCodeExpires = new Date(Date.now() + 10*60*1000);
      await user.save();
      // Send email (implement sendMfaCode function)
      await sendMfaCode(user.email, code);
      return res.json({ requiresMfa: true, tempToken, userId: user._id });
    }
    
    // No MFA: return full tokens
    const { accessToken, refreshToken } = generateTokens(user._id);
    await RefreshToken.create({ token: refreshToken, userId: user._id });
    res.json({ accessToken, refreshToken, user: { id: user._id, name: user.name, email, role: user.role } });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// New endpoint: verify MFA code and complete login
exports.verifyMfa = async (req, res) => {
  try {
    const { tempToken, code } = req.body;
    const decoded = jwt.verify(tempToken, process.env.JWT_SECRET);
    if (!decoded.mfaPending) return res.status(400).json({ message: 'Invalid temp token' });
    const user = await User.findById(decoded.id);
    if (!user) return res.status(404).json({ message: 'User not found' });
    if (user.mfaTempCode !== code || user.mfaCodeExpires < new Date()) {
      return res.status(400).json({ message: 'Invalid or expired code' });
    }
    // Clear temp data
    user.mfaTempCode = null;
    user.mfaCodeExpires = null;
    await user.save();
    const { accessToken, refreshToken } = generateTokens(user._id);
    await RefreshToken.create({ token: refreshToken, userId: user._id });
    res.json({ accessToken, refreshToken, user: { id: user._id, name: user.name, email: user.email, role: user.role } });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

exports.refreshToken = async (req, res) => {
  const { refreshToken } = req.body;
  if (!refreshToken) return res.status(401).json({ message: 'Refresh token required' });

  try {
    const stored = await RefreshToken.findOne({ token: refreshToken });
    if (!stored) return res.status(403).json({ message: 'Invalid refresh token' });

    const decoded = jwt.verify(refreshToken, process.env.JWT_REFRESH_SECRET || 'fallback_refresh_change_me');
    const user = await User.findById(decoded.id);
    if (!user) return res.status(403).json({ message: 'User not found' });

    // Delete old refresh token (rotate)
    await RefreshToken.deleteOne({ token: refreshToken });
    
    const { accessToken, refreshToken: newRefreshToken } = generateTokens(user._id);
    await RefreshToken.create({ token: newRefreshToken, userId: user._id });

    res.json({ accessToken, refreshToken: newRefreshToken });
  } catch (error) {
    res.status(403).json({ message: 'Invalid refresh token' });
  }
};

exports.logout = async (req, res) => {
  const { refreshToken } = req.body;
  if (refreshToken) {
    await RefreshToken.deleteOne({ token: refreshToken });
  }
  res.json({ message: 'Logged out successfully' });
};

exports.getMfaStatus = async (req, res) => {
  try {
    const user = await User.findById(req.user.id);
    res.json({ enabled: user.mfaEnabled });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

exports.enableMfa = async (req, res) => {
  try {
    const user = await User.findById(req.user.id);
    if (!user) return res.status(404).json({ message: 'User not found' });
    const code = generateCode();
    user.mfaTempCode = code;
    user.mfaCodeExpires = new Date(Date.now() + 10 * 60 * 1000);
    await user.save();
    await sendMfaCode(user.email, code);
    res.json({ message: 'Verification code sent to your email' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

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