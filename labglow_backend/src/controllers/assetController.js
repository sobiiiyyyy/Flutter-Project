const db = require('../config/db');

class AssetController {
    // --- LAB MANAGEMENTS ---
    async getLabs(req, res) {
        try {
            const [rows] = await db.execute('SELECT * FROM labs');
            res.status(200).json(rows);
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async createLab(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Forbidden Access" });
        const { lab_name, location } = req.body;
        try {
            await db.execute('INSERT INTO labs (lab_name, location) VALUES (?, ?)', [lab_name, location]);
            res.status(201).json({ message: "New Lab space initialized." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async updateLab(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Forbidden Access" });
        const { id, lab_name, location } = req.body;
        try {
            await db.execute('UPDATE labs SET lab_name = ?, location = ? WHERE id = ?', [lab_name, location, id]);
            res.status(200).json({ message: "Lab infrastructure metrics updated." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async deleteLab(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Forbidden Access" });
        const { id } = req.params;
        try {
            await db.execute('DELETE FROM labs WHERE id = ?', [id]);
            res.status(200).json({ message: "Lab destroyed cleanly from database catalogs." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    // --- EQUIPMENT MANAGEMENTS ---
    async getAssetsByLab(req, res) {
        const { labId } = req.params;
        try {
            const [rows] = await db.execute('SELECT * FROM assets WHERE lab_id = ?', [labId]);
            res.status(200).json(rows);
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async createAsset(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Forbidden" });
        const { lab_id, asset_tag, name, item_type, required_clearance } = req.body;
        try {
            await db.execute(
                'INSERT INTO assets (lab_id, asset_tag, name, item_type, required_clearance) VALUES (?, ?, ?, ?, ?)',
                [lab_id, asset_tag, name, item_type, required_clearance]
            );
            res.status(201).json({ message: "Equipment entry generated." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async updateAsset(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Forbidden" });
        const { id, name, item_type, required_clearance, status } = req.body;
        try {
            await db.execute(
                'UPDATE assets SET name = ?, item_type = ?, required_clearance = ?, status = ? WHERE id = ?',
                [name, item_type, required_clearance, status, id]
            );
            res.status(200).json({ message: "Asset profile tracking updated." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async deleteAsset(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Forbidden" });
        const { id } = req.params;
        try {
            await db.execute('DELETE FROM assets WHERE id = ?', [id]);
            res.status(200).json({ message: "Asset entry dropped successfully." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    // --- WORKFLOW RESERVATIONS SCHEDULING ---
    async requestBooking(req, res) {
        const { assetId, date, startTime, endTime } = req.body;
        try {
            const [assets] = await db.execute('SELECT * FROM assets WHERE id = ?', [assetId]);
            if (assets.length === 0) return res.status(404).json({ message: "Device profile not found" });
            
            if (req.user.clearance < assets[0].required_clearance) {
                return res.status(403).json({ message: "Action Blocked: Insufficient Profile Clearance Level." });
            }

            await db.execute(
                'INSERT INTO reservations (user_id, asset_id, reservation_date, start_time, end_time, status) VALUES (?, ?, ?, ?, ?, ?)',
                [req.user.id, assetId, date, startTime, endTime, 'Pending_Approval']
            );
            res.status(201).json({ message: "Reservation successfully staged for processing." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async getAdminReservations(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Unauthorized" });
        try {
            const [rows] = await db.execute(`
                SELECT r.*, u.name as user_name, u.email as user_email, a.name as asset_name, l.lab_name, l.location 
                FROM reservations r
                JOIN users u ON r.user_id = u.id
                JOIN assets a ON r.asset_id = a.id
                JOIN labs l ON a.lab_id = l.id
                ORDER BY r.created_at DESC
            `);
            res.status(200).json(rows);
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async getUserReservations(req, res) {
        try {
            const [rows] = await db.execute(`
                SELECT r.*, a.name as asset_name, l.lab_name, l.location 
                FROM reservations r
                JOIN assets a ON r.asset_id = a.id
                JOIN labs l ON a.lab_id = l.id
                WHERE r.user_id = ? ORDER BY r.created_at DESC`, [req.user.id]);
            res.status(200).json(rows);
        } catch (error) { res.status(500).json({ error: error.message }); }
    }

    async processApproval(req, res) {
        if (req.user.role !== 'Admin') return res.status(403).json({ message: "Unauthorized" });
        const { reservationId, action, notes } = req.body; 
        try {
            await db.execute('UPDATE reservations SET status = ?, admin_notes = ? WHERE id = ?', [action, notes, reservationId]);
            if (action === 'Approved') {
                const [resDetails] = await db.execute('SELECT asset_id FROM reservations WHERE id = ?', [reservationId]);
                await db.execute('UPDATE assets SET status = "Reserved" WHERE id = ?', [resDetails[0].asset_id]);
            }
            res.status(200).json({ message: "Workflow record finalized." });
        } catch (error) { res.status(500).json({ error: error.message }); }
    }
}

module.exports = new AssetController();