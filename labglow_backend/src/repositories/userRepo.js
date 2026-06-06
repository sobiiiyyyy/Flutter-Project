const db = require('../config/db');

class UserRepository {
    async findByEmail(email) {
        // Enforce safe parameterized queries to prevent SQL injections
        const [rows] = await db.execute('SELECT * FROM users WHERE email = ?', [email]);
        return rows[0]; // Returns the first matching user row found in MySQL
    }
}

// CRITICAL: You must export an INSTANCE of the class using the 'new' keyword
module.exports = new UserRepository();