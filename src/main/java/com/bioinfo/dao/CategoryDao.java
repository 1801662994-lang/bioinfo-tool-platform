package com.bioinfo.dao;

import com.bioinfo.model.Category;
import com.bioinfo.util.DBUtil;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/** 分类数据访问。全部使用 PreparedStatement 参数化查询，避免 SQL 注入。 */
public class CategoryDao {

    public List<Category> findAllWithCount() {
        String sql = "select c.id, c.name, c.description, c.sort, "
                + "(select count(*) from bio_tool t where t.category_id = c.id) as tool_count "
                + "from bio_category c order by c.sort, c.id";
        List<Category> list = new ArrayList<>();
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(map(rs));
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询分类失败", e);
        }
        return list;
    }

    public Category findById(int id) {
        String sql = "select c.id, c.name, c.description, c.sort, "
                + "(select count(*) from bio_tool t where t.category_id = c.id) as tool_count "
                + "from bio_category c where c.id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? map(rs) : null;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询分类失败", e);
        }
    }

    public int insert(String name, String description, int sort) {
        String sql = "insert into bio_category (name, description, sort) values (?, ?, ?)";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, name);
            ps.setString(2, description);
            ps.setInt(3, sort);
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("新增分类失败：" + e.getMessage(), e);
        }
    }

    public int update(int id, String name, String description, int sort) {
        String sql = "update bio_category set name = ?, description = ?, sort = ? where id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, name);
            ps.setString(2, description);
            ps.setInt(3, sort);
            ps.setInt(4, id);
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("修改分类失败：" + e.getMessage(), e);
        }
    }

    public int delete(int id) {
        String sql = "delete from bio_category where id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, id);
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("该分类下仍有工具，无法删除", e);
        }
    }

    public int countTools(int categoryId) {
        String sql = "select count(*) from bio_tool where category_id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, categoryId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("统计分类工具数失败", e);
        }
    }

    private Category map(ResultSet rs) throws SQLException {
        Category c = new Category();
        c.setId(rs.getInt("id"));
        c.setName(rs.getString("name"));
        c.setDescription(rs.getString("description"));
        c.setSort(rs.getInt("sort"));
        c.setToolCount(rs.getInt("tool_count"));
        return c;
    }
}