const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const { register, login, refreshToken, logout,verifyMfa,getMfaStatus,enableMfa,verifyEnableMfa,disableMfa } = require('../controllers/authController');

router.post('/register', register);
router.post('/login', login);
router.post('/refresh', refreshToken);
router.post('/logout', logout);
router.post('/verifyMfa', verifyMfa);
router.get('/mfa/status', protect, getMfaStatus);
router.post('/mfa/enable', protect, enableMfa);
router.post('/mfa/verify-enable', protect, verifyEnableMfa);
router.post('/mfa/disable', protect, disableMfa);

module.exports = router;