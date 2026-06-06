const db = require('../config/db');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');

exports.register = async (req, res) => {
    const { name, email, password, role } = req.body;
    try {
        const roleMap = { 'Student': 1, 'Staff': 2, 'Faculty': 3, 'Admin': 4 };
        const clearance = roleMap[role] || 1;
        const passwordHash = await bcrypt.hash(password, 10);
        await db.execute(
            'INSERT INTO users (name, email, password_hash, role, clearance_level) VALUES (?, ?, ?, ?, ?)',
            [name, email, passwordHash, role, clearance]
        );
        res.status(201).json({ message: "Registration successful" });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
};

exports.login = async (req, res) => {
    const { email, password } = req.body;
    try {
        const [users] = await db.execute('SELECT * FROM users WHERE email = ?', [email]);
        if (users.length === 0) return res.status(401).json({ message: "Invalid credentials" });

        const user = users[0];
        const isMatch = await bcrypt.compare(password, user.password_hash);
        if (!isMatch) return res.status(401).json({ message: "Invalid credentials" });

        const token = jwt.sign({ id: user.id, role: user.role }, process.env.JWT_SECRET || 'secret', { expiresIn: '24h' });
        res.json({ token, user: { id: user.id, name: user.name, email: user.email, role: user.role } });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
};