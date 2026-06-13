const db = require('../config/db');

class AssetRepository {
    async getAllAssets() {
        const [rows] = await db.execute('SELECT * FROM assets');
        return rows;
    }

    async createReservation(userId, assetId, date, startTime, endTime, status) {
        const [result] = await db.execute(
            'INSERT INTO reservations (user_id, asset_id, reservation_date, start_time, end_time, status) VALUES (?, ?, ?, ?, ?, ?)',
            [userId, assetId, date, startTime, endTime, status]
        );
        return result.insertId;
    }
}

module.exports = new AssetRepository();