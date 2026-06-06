const db = require('../config/db');

class AssetRepository {
    async getAllAssets() {
        const [rows] = await db.execute('SELECT * FROM assets');
        return rows;
    }

    async createReservation(userId, assetId, startTime, endTime, status) {
        const [result] = await db.execute(
            'INSERT INTO reservations (user_id, asset_id, start_time, end_time, status) VALUES (?, ?, ?, ?, ?)',
            [userId, assetId, startTime, endTime, status]
        );
        return result.insertId;
    }
}

// CRITICAL: Ensure 'new' is present here as well!
module.exports = new AssetRepository();