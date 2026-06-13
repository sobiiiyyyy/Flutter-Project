const db = require('../config/db');

class AssetController {

    // ── LABS ──────────────────────────────────────────────────────────────────

    async getLabs(req, res) {
        try {
            const [rows] = await db.execute('SELECT * FROM labs ORDER BY created_at DESC');
            return res.status(200).json(rows);
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    async createLab(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Forbidden. Admin access required.' });
        }
        const { lab_name, location } = req.body;
        if (!lab_name || !location) {
            return res.status(400).json({ message: 'lab_name and location are required.' });
        }
        try {
            await db.execute(
                'INSERT INTO labs (lab_name, location) VALUES (?, ?)',
                [lab_name.trim(), location.trim()]
            );
            return res.status(201).json({ message: 'Lab created successfully.' });
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    async updateLab(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Forbidden. Admin access required.' });
        }
        const { id, lab_name, location } = req.body;
        if (!id || !lab_name || !location) {
            return res.status(400).json({ message: 'id, lab_name, and location are required.' });
        }
        try {
            await db.execute(
                'UPDATE labs SET lab_name = ?, location = ? WHERE id = ?',
                [lab_name.trim(), location.trim(), id]
            );
            return res.status(200).json({ message: 'Lab updated successfully.' });
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    async deleteLab(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Forbidden. Admin access required.' });
        }
        const { id } = req.params;
        try {
            await db.execute('DELETE FROM labs WHERE id = ?', [id]);
            return res.status(200).json({ message: 'Lab deleted successfully.' });
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    // ── ASSETS / EQUIPMENT ────────────────────────────────────────────────────

    async getAssetsByLab(req, res) {
        const { labId } = req.params;
        try {
            const [rows] = await db.execute(
                'SELECT * FROM assets WHERE lab_id = ? ORDER BY name',
                [labId]
            );
            return res.status(200).json(rows);
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    async createAsset(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Forbidden. Admin access required.' });
        }
        const { lab_id, asset_tag, name, item_type, required_clearance } = req.body;
        if (!lab_id || !asset_tag || !name || !item_type || required_clearance == null) {
            return res.status(400).json({ message: 'All fields are required.' });
        }
        try {
            await db.execute(
                'INSERT INTO assets (lab_id, asset_tag, name, item_type, required_clearance) VALUES (?, ?, ?, ?, ?)',
                [lab_id, asset_tag.trim(), name.trim(), item_type.trim(), required_clearance]
            );
            return res.status(201).json({ message: 'Equipment added successfully.' });
        } catch (err) {
            // Duplicate asset_tag
            if (err.code === 'ER_DUP_ENTRY') {
                return res.status(409).json({ message: 'Asset tag already exists. Use a unique tag.' });
            }
            return res.status(500).json({ error: err.message });
        }
    }

    async updateAsset(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Forbidden. Admin access required.' });
        }
        const { id, name, item_type, required_clearance, status } = req.body;
        if (!id || !name || !item_type || required_clearance == null || !status) {
            return res.status(400).json({ message: 'All fields are required.' });
        }
        try {
            await db.execute(
                'UPDATE assets SET name = ?, item_type = ?, required_clearance = ?, status = ? WHERE id = ?',
                [name.trim(), item_type.trim(), required_clearance, status, id]
            );
            return res.status(200).json({ message: 'Equipment updated successfully.' });
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    async deleteAsset(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Forbidden. Admin access required.' });
        }
        const { id } = req.params;
        try {
            await db.execute('DELETE FROM assets WHERE id = ?', [id]);
            return res.status(200).json({ message: 'Equipment deleted successfully.' });
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    // ── RESERVATIONS ──────────────────────────────────────────────────────────

    // POST /api/reservations  — user submits a booking request
    async requestBooking(req, res) {
        const { assetId, date, startTime, endTime } = req.body;
        if (!assetId || !date || !startTime || !endTime) {
            return res.status(400).json({ message: 'assetId, date, startTime, endTime are required.' });
        }
        try {
            const [assets] = await db.execute('SELECT * FROM assets WHERE id = ?', [assetId]);
            if (assets.length === 0) {
                return res.status(404).json({ message: 'Equipment not found.' });
            }
            const asset = assets[0];

            // Clearance check
            if (req.user.clearance < asset.required_clearance) {
                return res.status(403).json({
                    message: `Insufficient clearance. This equipment requires Level ${asset.required_clearance}.`,
                });
            }

            // Check availability (no overlapping approved reservations on same day)
            const [conflicts] = await db.execute(
                `SELECT id FROM reservations
                 WHERE asset_id = ? AND reservation_date = ? AND status = 'Approved'
                   AND NOT (end_time <= ? OR start_time >= ?)`,
                [assetId, date, startTime, endTime]
            );
            if (conflicts.length > 0) {
                return res.status(409).json({ message: 'This equipment is already booked for that time slot.' });
            }

            await db.execute(
                'INSERT INTO reservations (user_id, asset_id, reservation_date, start_time, end_time, status) VALUES (?, ?, ?, ?, ?, ?)',
                [req.user.id, assetId, date, startTime, endTime, 'Pending_Approval']
            );
            return res.status(201).json({ message: 'Reservation submitted. Awaiting admin approval.' });
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    // GET /api/reservations/admin — admin sees all reservations
    async getAdminReservations(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Admin access required.' });
        }
        try {
            const [rows] = await db.execute(`
                SELECT
                    r.id, r.status, r.reservation_date, r.start_time, r.end_time, r.admin_notes, r.created_at,
                    u.name  AS user_name,
                    u.email AS user_email,
                    u.role  AS user_role,
                    a.name  AS asset_name,
                    a.item_type,
                    l.lab_name,
                    l.location
                FROM reservations r
                JOIN users  u ON r.user_id  = u.id
                JOIN assets a ON r.asset_id = a.id
                JOIN labs   l ON a.lab_id   = l.id
                ORDER BY r.created_at DESC
            `);
            return res.status(200).json(rows);
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    // GET /api/reservations/user — user sees their own reservations
    async getUserReservations(req, res) {
        try {
            const [rows] = await db.execute(`
                SELECT
                    r.id, r.status, r.reservation_date, r.start_time, r.end_time, r.admin_notes, r.created_at,
                    a.name AS asset_name,
                    a.item_type,
                    l.lab_name,
                    l.location
                FROM reservations r
                JOIN assets a ON r.asset_id = a.id
                JOIN labs   l ON a.lab_id   = l.id
                WHERE r.user_id = ?
                ORDER BY r.created_at DESC
            `, [req.user.id]);
            return res.status(200).json(rows);
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }

    // POST /api/reservations/approve — admin approves or rejects
    async processApproval(req, res) {
        if (req.user.role !== 'Admin') {
            return res.status(403).json({ message: 'Admin access required.' });
        }
        const { reservationId, action, notes } = req.body;
        const allowed = ['Approved', 'Rejected'];
        if (!reservationId || !allowed.includes(action)) {
            return res.status(400).json({ message: "reservationId and action ('Approved'|'Rejected') are required." });
        }
        try {
            await db.execute(
                'UPDATE reservations SET status = ?, admin_notes = ? WHERE id = ?',
                [action, notes || '', reservationId]
            );
            if (action === 'Approved') {
                const [res2] = await db.execute(
                    'SELECT asset_id FROM reservations WHERE id = ?',
                    [reservationId]
                );
                if (res2.length > 0) {
                    await db.execute(
                        "UPDATE assets SET status = 'Reserved' WHERE id = ?",
                        [res2[0].asset_id]
                    );
                }
            }
            return res.status(200).json({ message: `Reservation ${action} successfully.` });
        } catch (err) {
            return res.status(500).json({ error: err.message });
        }
    }
}

module.exports = new AssetController();