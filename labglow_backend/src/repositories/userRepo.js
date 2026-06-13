const db = require('../config/db');

class UserRepository {
    async findByEmail(email) {
        const [rows] = await db.execute(
            'SELECT * FROM users WHERE email = ?',
            [email]
        );
        return rows[0] || null;
    }

    async createUser(name, email, passwordHash, role, clearanceLevel) {
        const [result] = await db.execute(
            'INSERT INTO users (name, email, password_hash, role, clearance_level) VALUES (?, ?, ?, ?, ?)',
            [name, email, passwordHash, role, clearanceLevel]
        );
        return result.insertId;
    }
}

module.exports = new UserRepository();