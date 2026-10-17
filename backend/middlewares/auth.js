const { verifyToken } = require('../services/auth');
const User = require('../models/User');

/**
 * Resolves a verified token to a current account. A JWT stays valid for its
 * whole lifetime even if the account is later removed or suspended, so the
 * record is re-checked on every request. Without this, a stale session kept
 * creating and listing data under an id no account owns, and other clients
 * signing in to the real account could not see it.
 */
async function resolveSessionUser(tokenUser) {
  if (!tokenUser?._id) return { error: 'Invalid or expired token', status: 401 };
  // The configured administrator has no database record (see ADMIN_SETUP.md).
  if (tokenUser.role === 'admin') return { user: tokenUser };
  const account = await User.findById(tokenUser._id).select('role isActive').lean();
  if (!account) return { error: 'Session expired. Please sign in again.', status: 401 };
  if (account.isActive === false) {
    return { error: 'Account suspended. Contact support.', status: 403 };
  }
  return { user: { ...tokenUser, role: account.role } };
}

async function checkAuth(req, res, next) {
  const token = req.cookies?.token || req.get('authorization')?.replace(/^Bearer\s+/i, '');
  if (!token) return res.status(401).json({ error: 'Unauthorized' });

  const tokenUser = verifyToken(token);
  if (!tokenUser) return res.status(401).json({ error: 'Invalid or expired token' });

  const session = await resolveSessionUser(tokenUser);
  if (session.error) return res.status(session.status).json({ error: session.error });

  req.user = session.user;
  return next();
}

function checkRole(...roles) {
  return (req, res, next) => {
    if (!roles.includes(req.user.role)) {
      return res.status(403).json({ error: 'Forbidden' });
    }
    return next();
  };
}

module.exports = { checkAuth, checkRole, resolveSessionUser };
