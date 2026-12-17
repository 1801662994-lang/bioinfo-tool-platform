package com.bioinfo.dao;

import com.bioinfo.model.Page;
import com.bioinfo.model.Tool;
import com.bioinfo.util.DBUtil;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/**
 * 工具资源数据访问。
 * 动态条件使用 ? 占位符 + 参数列表，杜绝字符串拼接 SQL 带来的注入风险。
 */
public class ToolDao {

    private static final String BASE_SELECT =
            "select t.id, t.category_id, c.name as category_name, t.name, t.description, t.homepage, "
            + "t.language, t.license, t.view_count, "
            + "date_format(t.create_time, '%Y-%m-%d %H:%i') as create_time "
            + "from bio_tool t join bio_category c on c.id = t.category_id ";

    /** 分页 + 分类过滤 + 关键词检索。categoryId <= 0 表示全部分类。 */
    public Page<Tool> search(int categoryId, String keyword, int pageNo, int pageSize) {
        StringBuilder where = new StringBuilder(" where 1 = 1");
        List<Object> params = new ArrayList<>();
        if (categoryId > 0) {
            where.append(" and t.category_id = ?");
            params.add(categoryId);
        }
        if (keyword != null && !keyword.isBlank()) {
            where.append(" and (t.name like ? or t.description like ?)");
            String like = "%" + keyword.trim() + "%";
            params.add(like);
            params.add(like);
        }

        long total = 0;
        String countSql = "select count(*) from bio_tool t" + where;
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(countSql)) {
            bind(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    total = rs.getLong(1);
                }
            }
        } catch (SQLException e) {
            throw new IllegalStateException("统计工具数量失败", e);
        }

        List<Tool> list = new ArrayList<>();
        String listSql = BASE_SELECT + where + " order by t.id limit ?, ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(listSql)) {
            int index = bind(ps, params);
            ps.setInt(index, Math.max(0, (pageNo - 1) * pageSize));
            ps.setInt(index + 1, pageSize);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询工具列表失败", e);
        }
        return new Page<>(list, pageNo, pageSize, total);
    }

    public Tool findById(int id) {
        String sql = BASE_SELECT + " where t.id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? map(rs) : null;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询工具详情失败", e);
        }
    }

    public List<Tool> findRelated(int categoryId, int excludeId, int limit) {
        String sql = BASE_SELECT + " where t.category_id = ? and t.id <> ? order by t.view_count desc, t.id limit ?";
        List<Tool> list = new ArrayList<>();
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, categoryId);
            ps.setInt(2, excludeId);
            ps.setInt(3, limit);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        } catch (SQLException e) {
            throw new IllegalStateException("查询相关工具失败", e);
        }
        return list;
    }

    public int insert(Tool tool) {
        String sql = "insert into bio_tool (category_id, name, description, homepage, language, license) "
                + "values (?, ?, ?, ?, ?, ?)";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, tool.getCategoryId());
            ps.setString(2, tool.getName());
            ps.setString(3, tool.getDescription());
            ps.setString(4, tool.getHomepage());
            ps.setString(5, tool.getLanguage());
            ps.setString(6, tool.getLicense());
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("新增工具失败：" + e.getMessage(), e);
        }
    }

    public int update(Tool tool) {
        String sql = "update bio_tool set category_id = ?, name = ?, description = ?, homepage = ?, "
                + "language = ?, license = ? where id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, tool.getCategoryId());
            ps.setString(2, tool.getName());
            ps.setString(3, tool.getDescription());
            ps.setString(4, tool.getHomepage());
            ps.setString(5, tool.getLanguage());
            ps.setString(6, tool.getLicense());
            ps.setInt(7, tool.getId());
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("修改工具失败：" + e.getMessage(), e);
        }
    }

    public int delete(int id) {
        String sql = "delete from bio_tool where id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, id);
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IllegalStateException("删除工具失败：" + e.getMessage(), e);
        }
    }

    public void increaseView(int id) {
        String sql = "update bio_tool set view_count = view_count + 1 where id = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, id);
            ps.executeUpdate();
        } catch (SQLException e) {
            // 浏览量统计失败不影响主流程
        }
    }

    public boolean existsByName(String name, int excludeId) {
        String sql = "select count(*) from bio_tool where name = ? and id <> ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, name);
            ps.setInt(2, excludeId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        } catch (SQLException e) {
            throw new IllegalStateException("校验工具名称失败", e);
        }
    }

    public long countAll() {
        String sql = "select count(*) from bio_tool";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            return rs.next() ? rs.getLong(1) : 0L;
        } catch (SQLException e) {
            throw new IllegalStateException("统计工具总数失败", e);
        }
    }

    private int bind(PreparedStatement ps, List<Object> params) throws SQLException {
        int index = 1;
        for (Object value : params) {
            if (value instanceof Integer) {
                ps.setInt(index++, (Integer) value);
            } else {
                ps.setString(index++, String.valueOf(value));
            }
        }
        return index;
    }

    private Tool map(ResultSet rs) throws SQLException {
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
        return t;
    }
}