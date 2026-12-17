package com.bioinfo.util;

import com.bioinfo.model.User;
import jakarta.servlet.http.HttpServletRequest;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * 业务操作日志：同时写数据库 op_log 表和 Tomcat 应用日志，
 * 便于课程要求中的“业务日志留存 + 日志轮转”验收。
 */
public final class OpLog {

    private static final Logger LOG = Logger.getLogger("com.bioinfo.oplog");

    private OpLog() {
    }

    public static void write(HttpServletRequest request, String action, String detail) {
        User user = SessionUtil.currentUser(request);
        String username = user == null ? "-" : user.getUsername();
        String ip = clientIp(request);
        LOG.info("action=" + action + " user=" + username + " ip=" + ip + " detail=" + detail);

        String sql = "insert into op_log (username, action, detail, ip) values (?, ?, ?, ?)";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, username);
            ps.setString(2, action);
            ps.setString(3, detail != null && detail.length() > 500 ? detail.substring(0, 500) : detail);
            ps.setString(4, ip);
            ps.executeUpdate();
        } catch (SQLException e) {
            LOG.log(Level.WARNING, "写入操作日志失败：" + e.getMessage(), e);
        }
    }

    private static String clientIp(HttpServletRequest request) {
        String forwarded = request.getHeader("X-Forwarded-For");
        if (forwarded != null && !forwarded.isBlank()) {
            int comma = forwarded.indexOf(',');
            return (comma > 0 ? forwarded.substring(0, comma) : forwarded).trim();
        }
        return request.getRemoteAddr();
    }
}