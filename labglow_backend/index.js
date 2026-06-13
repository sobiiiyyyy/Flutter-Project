require('dotenv').config();
const express    = require('express');
const cors       = require('cors');
const authCtrl   = require('./src/controllers/authController');
const assetCtrl  = require('./src/controllers/assetController');
const verifyToken = require('./src/middleware/authMiddleware');

const app = express();

// ── Middleware ──────────────────────────────────────────────────────────────
app.use(cors());
app.use(express.json());

// ── Health check ────────────────────────────────────────────────────────────
app.get('/api/health', (req, res) => res.json({ status: 'ok', app: 'LabGlow API' }));

// ── Auth routes (no token required) ────────────────────────────────────────
app.post('/api/auth/register', (req, res) => authCtrl.register(req, res));
app.post('/api/auth/login',    (req, res) => authCtrl.login(req, res));

// ── Lab routes ──────────────────────────────────────────────────────────────
app.get   ('/api/labs',         verifyToken, (req, res) => assetCtrl.getLabs(req, res));
app.post  ('/api/labs',         verifyToken, (req, res) => assetCtrl.createLab(req, res));
app.put   ('/api/labs',         verifyToken, (req, res) => assetCtrl.updateLab(req, res));
app.delete('/api/labs/:id',     verifyToken, (req, res) => assetCtrl.deleteLab(req, res));

// ── Asset routes ────────────────────────────────────────────────────────────
app.get   ('/api/labs/:labId/assets', verifyToken, (req, res) => assetCtrl.getAssetsByLab(req, res));
app.post  ('/api/assets',             verifyToken, (req, res) => assetCtrl.createAsset(req, res));
app.put   ('/api/assets',             verifyToken, (req, res) => assetCtrl.updateAsset(req, res));
app.delete('/api/assets/:id',         verifyToken, (req, res) => assetCtrl.deleteAsset(req, res));

// ── Reservation routes ──────────────────────────────────────────────────────
// ORDER MATTERS: /reservations/user and /reservations/admin must come before /:id routes
app.get ('/api/reservations/user',    verifyToken, (req, res) => assetCtrl.getUserReservations(req, res));
app.get ('/api/reservations/admin',   verifyToken, (req, res) => assetCtrl.getAdminReservations(req, res));
app.post('/api/reservations',         verifyToken, (req, res) => assetCtrl.requestBooking(req, res));
app.post('/api/reservations/approve', verifyToken, (req, res) => assetCtrl.processApproval(req, res));

// ── 404 fallback ─────────────────────────────────────────────────────────────
app.use((req, res) => res.status(404).json({ message: 'Endpoint not found.' }));

// ── Start ─────────────────────────────────────────────────────────────────────
const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
    console.log(`[SERVER OK] LabGlow API running → http://localhost:${PORT}`);
});