// Simple in-memory store (for production use Redis or MongoDB)
const idempotencyStore = new Map();

exports.idempotent = (req, res, next) => {
  const key = req.headers['idempotency-key'];
  if (!key) return next();
  
  if (idempotencyStore.has(key)) {
    return res.status(409).json({ message: 'Duplicate request', data: idempotencyStore.get(key) });
  }
  
  // Store original send
  const originalSend = res.json;
  res.json = function(data) {
    idempotencyStore.set(key, data);
    // Clean up after 24 hours
    setTimeout(() => idempotencyStore.delete(key), 24 * 60 * 60 * 1000);
    originalSend.call(this, data);
  };
  next();
};