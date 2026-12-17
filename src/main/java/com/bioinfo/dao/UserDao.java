package com.bioinfo.dao;

import com.bioinfo.model.User;
import com.bioinfo.util.DBUtil;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

/** 用户数据访问。 */
public class UserDao {

    public User findByUsername(String username) {
        String sql = "select id, username, password, role, date_format(create_time, '%Y-%m-%d %H:%i') as create_time "
                + "from sys_user where username = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, username);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return null;
                }
                User user = new User();
                user.setId(rs.getInt("id"));
                user.setUsername(rs.getString("username"));
                user.setPasswordHash(rs.getString("password"));
                user.setRole(rs.getString("role"));
                user.setCreateTime(rs.getString("create_time"));
                return user;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询用户失败", e);
        }
    }

    public boolean exists(String username) {
        String sql = "select count(*) from sys_user where username = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, username);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("校验用户名失败", e);
        }
    }

    public int insert(String username, String passwordHash, String role) {
        String sql = "insert into sys_user (username, password, role) values (?, ?, ?)";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, username);
            ps.setString(2, passwordHash);
            ps.setString(3, role);
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("注册失败：" + e.getMessage(), e);
        }
    }

    public long countAll() {
        String sql = "select count(*) from sys_user";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            return rs.next() ? rs.getLong(1) : 0L;
        } catch (SQLException e) {
            throw new IllegalStateException("统计用户数失败", e);
        }
    }
}