require('dotenv').config();
const express = require('express');
const cors = require('cors');
const authCtrl = require('./src/controllers/authController');
const assetCtrl = require('./src/controllers/assetController');
const verifyToken = require('./src/middleware/authMiddleware');

const app = express();
app.use(cors());
app.use(express.json());

// Auth
app.post('/api/auth/register', authCtrl.register);
app.post('/api/auth/login', authCtrl.login);

// Labs
app.get('/api/labs', verifyToken, assetCtrl.getLabs);
app.post('/api/labs', verifyToken, assetCtrl.createLab);
app.put('/api/labs', verifyToken, assetCtrl.updateLab);
app.delete('/api/labs/:id', verifyToken, assetCtrl.deleteLab);

// Assets
app.get('/api/labs/:labId/assets', verifyToken, assetCtrl.getAssetsByLab);
app.post('/api/assets', verifyToken, assetCtrl.createAsset);
app.put('/api/assets', verifyToken, assetCtrl.updateAsset);
app.delete('/api/assets/:id', verifyToken, assetCtrl.deleteAsset);

// Reservations
app.post('/api/reservations', verifyToken, assetCtrl.requestBooking);
app.get('/api/reservations/user', verifyToken, assetCtrl.getUserReservations);
app.get('/api/reservations/admin', verifyToken, assetCtrl.getAdminReservations);
app.post('/api/reservations/approve', verifyToken, assetCtrl.processApproval);

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => console.log(`[SERVER OK] LabGlow Core running on port ${PORT}`));