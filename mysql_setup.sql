-- Kasir Toko Baju Serba - Database Structure
CREATE DATABASE IF NOT EXISTS kasir_management;
USE kasir_management;

-- User khusus aplikasi untuk koneksi lokal XAMPP/Laragon
CREATE USER IF NOT EXISTS 'kasir_app'@'localhost' IDENTIFIED WITH mysql_native_password BY 'kasir123';
CREATE USER IF NOT EXISTS 'kasir_app'@'127.0.0.1' IDENTIFIED WITH mysql_native_password BY 'kasir123';
ALTER USER 'kasir_app'@'localhost' IDENTIFIED WITH mysql_native_password BY 'kasir123';
ALTER USER 'kasir_app'@'127.0.0.1' IDENTIFIED WITH mysql_native_password BY 'kasir123';
GRANT ALL PRIVILEGES ON kasir_management.* TO 'kasir_app'@'localhost';
GRANT ALL PRIVILEGES ON kasir_management.* TO 'kasir_app'@'127.0.0.1';
FLUSH PRIVILEGES;

-- 1. Cabang/Branch
CREATE TABLE branches (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    address TEXT,
    phone VARCHAR(20)
);

-- 2. User/Pegawai
CREATE TABLE users (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    username VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    role ENUM('owner', 'admin', 'karyawan') NOT NULL,
    baseSalary DOUBLE DEFAULT 0,
    kasbon DOUBLE DEFAULT 0,
    profileImageUrl TEXT,
    joinDate DATETIME NOT NULL,
    branchId VARCHAR(50),
    FOREIGN KEY (branchId) REFERENCES branches(id)
);

-- 3. Produk/Inventori
CREATE TABLE products (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    price DOUBLE NOT NULL,
    capitalPrice DOUBLE DEFAULT 0,
    stock INT NOT NULL,
    imageUrl TEXT,
    barcode VARCHAR(100),
    size VARCHAR(50),
    branchId VARCHAR(50),
    FOREIGN KEY (branchId) REFERENCES branches(id)
);

-- 4. Transaksi Penjualan
CREATE TABLE sales_transactions (
    id VARCHAR(50) PRIMARY KEY,
    date DATETIME NOT NULL,
    subtotalAmount DOUBLE NOT NULL,
    taxAmount DOUBLE NOT NULL,
    discountAmount DOUBLE DEFAULT 0,
    totalAmount DOUBLE NOT NULL,
    branchId VARCHAR(50),
    FOREIGN KEY (branchId) REFERENCES branches(id)
);

-- 5. Detail Item Transaksi
CREATE TABLE transaction_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    transactionId VARCHAR(50),
    productId VARCHAR(50),
    quantity INT NOT NULL,
    price DOUBLE NOT NULL, -- Harga saat transaksi
    FOREIGN KEY (transactionId) REFERENCES sales_transactions(id),
    FOREIGN KEY (productId) REFERENCES products(id)
);

-- 6. Pengeluaran (Expenses)
CREATE TABLE expenses (
    id VARCHAR(50) PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    amount DOUBLE NOT NULL,
    date DATETIME NOT NULL,
    description TEXT,
    branchId VARCHAR(50),
    userId VARCHAR(50),
    paymentMethod VARCHAR(50) DEFAULT 'cash',
    FOREIGN KEY (branchId) REFERENCES branches(id),
    FOREIGN KEY (userId) REFERENCES users(id)
);

-- 7. Shift Kasir
CREATE TABLE cashier_shifts (
    id VARCHAR(50) PRIMARY KEY,
    userId VARCHAR(50),
    startTime DATETIME NOT NULL,
    endTime DATETIME,
    openingCash DOUBLE NOT NULL,
    closingCash DOUBLE NOT NULL DEFAULT 0,
    expectedCash DOUBLE NOT NULL,
    totalSales DOUBLE NOT NULL,
    totalExpenses DOUBLE NOT NULL,
    status ENUM('open', 'closed') DEFAULT 'open',
    notes TEXT,
    branchId VARCHAR(50),
    FOREIGN KEY (userId) REFERENCES users(id),
    FOREIGN KEY (branchId) REFERENCES branches(id)
);

-- Data Awal
INSERT INTO branches (id, name) VALUES ('Pusat', 'Toko Pusat'), ('Toko A', 'Cabang Toko A'), ('Toko B', 'Cabang Toko B');
INSERT INTO users (id, name, username, password, role, joinDate, branchId) 
VALUES ('1', 'Budi (Owner)', 'owner', 'owner123', 'owner', NOW(), 'Pusat');
