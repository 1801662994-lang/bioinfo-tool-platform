-- ============================================================
-- 生物信息学工具资源管理平台 数据库结构
-- 基于开源项目 awesome-bioinformatics 二次开发
-- 字符集统一 utf8mb4，存储引擎 InnoDB
-- ============================================================

CREATE DATABASE IF NOT EXISTS bioinfo_db
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_general_ci;

USE bioinfo_db;

-- 1. 工具分类表
CREATE TABLE IF NOT EXISTS bio_category (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(64)  NOT NULL COMMENT '分类名称',
  description VARCHAR(255) NOT NULL DEFAULT '' COMMENT '分类说明',
  sort        INT          NOT NULL DEFAULT 0 COMMENT '排序号',
  create_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_category_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生物信息工具分类';

-- 2. 工具信息表
CREATE TABLE IF NOT EXISTS bio_tool (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  category_id INT          NOT NULL COMMENT '所属分类',
  name        VARCHAR(128) NOT NULL COMMENT '工具名称',
  description VARCHAR(1000) NOT NULL DEFAULT '' COMMENT '工具描述',
  homepage    VARCHAR(255) NOT NULL DEFAULT '' COMMENT '官网/GitHub地址',
  language    VARCHAR(64)  NOT NULL DEFAULT '' COMMENT '开发语言',
  license     VARCHAR(64)  NOT NULL DEFAULT '' COMMENT '开源协议',
  view_count  INT          NOT NULL DEFAULT 0  COMMENT '浏览次数',
  deploy_count INT         NOT NULL DEFAULT 0  COMMENT '部署包下载次数',
  create_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  update_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_tool_name (name),
  KEY idx_tool_category (category_id),
  CONSTRAINT fk_tool_category FOREIGN KEY (category_id) REFERENCES bio_category (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生物信息工具资源';

-- 3. 用户表（password 列存储 PBKDF2 加盐哈希，禁止明文）
CREATE TABLE IF NOT EXISTS sys_user (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  username    VARCHAR(50)  NOT NULL,
  password    VARCHAR(255) NOT NULL COMMENT 'PBKDF2 加盐哈希',
  role        VARCHAR(20)  NOT NULL DEFAULT 'user' COMMENT 'user / admin',
  create_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_user_name (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='平台用户';

-- 4. 用户收藏表
CREATE TABLE IF NOT EXISTS user_favorite (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  user_id     INT      NOT NULL,
  tool_id     INT      NOT NULL,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_user_tool (user_id, tool_id),
  CONSTRAINT fk_fav_user FOREIGN KEY (user_id) REFERENCES sys_user (id) ON DELETE CASCADE,
  CONSTRAINT fk_fav_tool FOREIGN KEY (tool_id) REFERENCES bio_tool (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户收藏关系';

-- 5. 业务操作日志表（安全审计用）
CREATE TABLE IF NOT EXISTS op_log (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  username    VARCHAR(50)  NOT NULL DEFAULT '-',
  action      VARCHAR(50)  NOT NULL,
  detail      VARCHAR(500) NOT NULL DEFAULT '',
  ip          VARCHAR(64)  NOT NULL DEFAULT '',
  create_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_log_time (create_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='业务操作日志';