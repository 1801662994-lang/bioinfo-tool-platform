package com.bioinfo.util;

import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Properties;

/**
 * 数据库连接工具。
 * 配置读取顺序：系统环境变量（DB_URL / DB_USER / DB_PASSWORD）优先，
 * 其次读取 WEB-INF/classes/db.properties。
 * 这样线上可以在启动脚本里注入账号密码，仓库中不出现明文口令。
 */
public final class DBUtil {

    private static final String URL;
    private static final String USER;
    private static final String PASSWORD;

    static {
        Properties props = new Properties();
        try (InputStream in = DBUtil.class.getClassLoader().getResourceAsStream("db.properties")) {
            if (in != null) {
                props.load(new InputStreamReader(in, StandardCharsets.UTF_8));
            }
            String driver = env("DB_DRIVER", props.getProperty("jdbc.driver", "com.mysql.cj.jdbc.Driver"));
            Class.forName(driver);
        } catch (Exception e) {
            throw new ExceptionInInitializerError(e);
        }
        URL = env("DB_URL", props.getProperty("jdbc.url"));
        USER = env("DB_USER", props.getProperty("jdbc.username"));
        PASSWORD = env("DB_PASSWORD", props.getProperty("jdbc.password"));

        try (Connection ignored = DriverManager.getConnection(URL, USER, PASSWORD)) {
            // 启动即探测一次连接，配置错误可尽早暴露
        } catch (SQLException e) {
            throw new ExceptionInInitializerError("数据库连接失败，请检查 db.properties：" + e.getMessage());
        }
    }

    private DBUtil() {
    }

    public static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(URL, USER, PASSWORD);
    }

    private static String env(String key, String fallback) {
        String value = System.getenv(key);
        return (value == null || value.isBlank()) ? fallback : value;
    }
}