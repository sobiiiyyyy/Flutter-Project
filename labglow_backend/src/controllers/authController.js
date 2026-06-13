const userRepo = require('../repositories/userRepo');
const bcrypt   = require('bcryptjs');
const jwt      = require('jsonwebtoken');

// Maps role string → clearance level integer
const CLEARANCE_MAP = {
    Student: 1,
    Teacher: 2,
    Faculty: 3,
    Admin:   4,
};

class AuthController {
    // POST /api/auth/register
    async register(req, res) {
        const { name, email, password, role } = req.body;

        if (!name || !email || !password || !role) {
            return res.status(400).json({ message: 'All fields are required.' });
        }

        const allowedRoles = ['Student', 'Teacher', 'Faculty'];
        if (!allowedRoles.includes(role)) {
            return res.status(400).json({ message: 'Invalid role. Choose Student, Teacher, or Faculty.' });
        }

        try {
            // Check duplicate email
            const existing = await userRepo.findByEmail(email.trim().toLowerCase());
            if (existing) {
                return res.status(409).json({ message: 'An account with this email already exists.' });
            }

            const passwordHash   = await bcrypt.hash(password, 10);
            const clearanceLevel = CLEARANCE_MAP[role] || 1;

            await userRepo.createUser(
                name.trim(),
                email.trim().toLowerCase(),
                passwordHash,
                role,
                clearanceLevel
            );

            return res.status(201).json({ message: 'Account created successfully. Please sign in.' });
        } catch (error) {
            console.error('[register error]', error);
            return res.status(500).json({ error: error.message });
        }
    }

    // POST /api/auth/login
    async login(req, res) {
        const { email, password } = req.body;

        if (!email || !password) {
            return res.status(400).json({ message: 'Email and password are required.' });
        }

        try {
            const user = await userRepo.findByEmail(email.trim().toLowerCase());
            if (!user) {
                return res.status(404).json({ message: 'No account found with this email.' });
            }

            const isMatch = await bcrypt.compare(password, user.password_hash);
            if (!isMatch) {
                return res.status(401).json({ message: 'Incorrect password.' });
            }

            const token = jwt.sign(
                {
                    id:        user.id,
                    role:      user.role,
                    clearance: user.clearance_level,
                },
                process.env.JWT_SECRET || 'super_secret_labglow_key_2026',
                { expiresIn: '8h' }
            );

            return res.status(200).json({
                token,
                user: {
                    id:              user.id,
                    name:            user.name,
                    email:           user.email,
                    role:            user.role,
                    clearance_level: user.clearance_level,
                },
            });
        } catch (error) {
            console.error('[login error]', error);
            return res.status(500).json({ error: error.message });
        }
    }
}

module.exports = new AuthController();