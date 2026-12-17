package com.bioinfo.dao;

import com.bioinfo.model.Tool;
import com.bioinfo.util.DBUtil;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** 收藏关系数据访问。 */
public class FavoriteDao {

    public boolean exists(int userId, int toolId) {
        String sql = "select count(*) from user_favorite where user_id = ? and tool_id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setInt(2, toolId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询收藏状态失败", e);
        }
    }

    public void add(int userId, int toolId) {
        String sql = "insert ignore into user_favorite (user_id, tool_id) values (?, ?)";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setInt(2, toolId);
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("收藏失败", e);
        }
    }

    public void remove(int userId, int toolId) {
        String sql = "delete from user_favorite where user_id = ? and tool_id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setInt(2, toolId);
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("取消收藏失败", e);
        }
    }

    public List<Tool> listByUser(int userId) {
        String sql = "select t.id, t.category_id, c.name as category_name, t.name, t.description, "
                + "t.homepage, t.language, t.license, t.view_count, "
                + "date_format(f.create_time, '%Y-%m-%d %H:%i') as create_time "
                + "from user_favorite f join bio_tool t on t.id = f.tool_id "
                + "join bio_category c on c.id = t.category_id "
                + "where f.user_id = ? order by f.create_time desc";
        List<Tool> list = new ArrayList<>();
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Tool t = new Tool();
                    t.setId(rs.getInt("id"));
                    t.setCategoryId(rs.getInt("category_id"));
                    t.setCategoryName(rs.getString("category_name"));
                    t.setName(rs.getString("name"));
                    t.setDescription(rs.getString("description"));
                    t.setHomepage(rs.getString("homepage"));
                    t.setLanguage(rs.getString("language"));
                    t.setLicense(rs.getString("license"));
                    t.setViewCount(rs.getInt("view_count"));
                    t.setCreateTime(rs.getString("create_time"));
                    list.add(t);
                }
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询我的收藏失败", e);
        }
        return list;
    }

    public Set<Integer> idsByUser(int userId) {
        String sql = "select tool_id from user_favorite where user_id = ?";
        Set<Integer> ids = new HashSet<>();
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ids.add(rs.getInt(1));
                }
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询收藏列表失败", e);
        }
        return ids;
    }

    public int countByUser(int userId) {
        String sql = "select count(*) from user_favorite where user_id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("统计收藏数失败", e);
        }
    }
}