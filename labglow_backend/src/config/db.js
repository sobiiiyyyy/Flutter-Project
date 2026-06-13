const mysql = require('mysql2');

const pool = mysql.createPool({
    host:             process.env.DB_HOST || '127.0.0.1',
    user:             process.env.DB_USER || 'root',
    password:         process.env.DB_PASS || '',
    database:         process.env.DB_NAME || 'labglow_db',
    waitForConnections: true,
    connectionLimit:  10,
    queueLimit:       0,
});

// Test connection on startup
pool.getConnection((err, connection) => {
    if (err) {
        console.error('[DB ERROR] Could not connect to MySQL:', err.message);
        process.exit(1);
    }
    console.log('[DB OK] Connected to MySQL — labglow_db');
    connection.release();
});

module.exports = pool.promise();