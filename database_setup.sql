-- ============================================================
-- LabGlow Database Setup Script
-- Run this in MySQL Workbench or via: mysql -u root -p < database_setup.sql
-- ============================================================

CREATE DATABASE IF NOT EXISTS labglow_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE labglow_db;

-- ── Users ─────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  name            VARCHAR(120)        NOT NULL,
  email           VARCHAR(180)        NOT NULL UNIQUE,
  password_hash   VARCHAR(255)        NOT NULL,
  role            ENUM('Admin','Student','Teacher','Faculty') NOT NULL DEFAULT 'Student',
  clearance_level TINYINT UNSIGNED    NOT NULL DEFAULT 1,
  created_at      TIMESTAMP           NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ── Labs ──────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS labs (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  lab_name   VARCHAR(120) NOT NULL,
  location   VARCHAR(200) NOT NULL,
  created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ── Assets / Equipment ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS assets (
  id                 INT AUTO_INCREMENT PRIMARY KEY,
  lab_id             INT          NOT NULL,
  asset_tag          VARCHAR(80)  NOT NULL UNIQUE,
  name               VARCHAR(160) NOT NULL,
  item_type          VARCHAR(80)  NOT NULL,
  required_clearance TINYINT UNSIGNED NOT NULL DEFAULT 1,
  status             ENUM('Available','Reserved','Maintenance') NOT NULL DEFAULT 'Available',
  created_at         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (lab_id) REFERENCES labs(id) ON DELETE CASCADE
);

-- ── Reservations ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS reservations (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  user_id          INT          NOT NULL,
  asset_id         INT          NOT NULL,
  reservation_date DATE         NOT NULL,
  start_time       TIME         NOT NULL,
  end_time         TIME         NOT NULL,
  status           ENUM('Pending_Approval','Approved','Rejected') NOT NULL DEFAULT 'Pending_Approval',
  admin_notes      TEXT,
  created_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
  FOREIGN KEY (asset_id) REFERENCES assets(id) ON DELETE CASCADE
);

-- ── Seed Admin Account ────────────────────────────────────────
-- Password: 110104  (bcrypt hash pre-generated with 10 rounds)
INSERT IGNORE INTO users (name, email, password_hash, role, clearance_level)
VALUES (
  'Admin',
  'admin@szabist.pk',
  '$2b$10$X9.0J0RazW3FoQ/3vdPUGuHGAPkT.PMAF1KGZP0N/P2NlEJMKAIne',
  'Admin',
  4
);
