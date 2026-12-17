-- 初始账号数据（口令为 PBKDF2 加盐哈希，admin123 / demo123）
USE bioinfo_db;
SET NAMES utf8mb4;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE sys_user;
SET FOREIGN_KEY_CHECKS = 1;

INSERT INTO sys_user (username, password, role) VALUES
('admin', 'pbkdf2$120000$Vp2+swbzRBGHxlhfxCz/JA==$G9w3LtLFSDdfOP2WYWS5L/ZKB+4gLfQiiJ9DWemjN20=', 'admin'),
('demo',  'pbkdf2$120000$j3b82NX6MptGgIxY8jLhUw==$onEf/yfRyRlSXbI94aJQMajSatka5syu38y6kEGxLFY=', 'user');