package com.bioinfo.servlet;

import com.bioinfo.dao.CategoryDao;
import com.bioinfo.dao.ToolDao;
import com.bioinfo.model.Page;
import com.bioinfo.model.Tool;
import com.bioinfo.util.OpLog;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

/** 管理后台：工具资源的新增、编辑、删除与检索。 */
@WebServlet("/admin/tools")
public class AdminToolServlet extends HttpServlet {

    private static final int PAGE_SIZE = 10;

    private final ToolDao toolDao = new ToolDao();
    private final CategoryDao categoryDao = new CategoryDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String action = ToolListServlet.trim(request.getParameter("action"));
        if ("new".equals(action) || "edit".equals(action)) {
            Tool tool;
            if ("edit".equals(action)) {
                tool = toolDao.findById(ToolListServlet.parseInt(request.getParameter("id"), 0));
                if (tool == null) {
                    redirect(request, response, "工具不存在");
                    return;
                }
            } else {
                tool = new Tool();
            }
            request.setAttribute("tool", tool);
            request.setAttribute("categories", categoryDao.findAllWithCount());
            request.getRequestDispatcher("/WEB-INF/views/admin/toolForm.jsp").forward(request, response);
            return;
        }

        int categoryId = ToolListServlet.parseInt(request.getParameter("cat"), 0);
        String keyword = ToolListServlet.trim(request.getParameter("q"));
        int pageNo = Math.max(1, ToolListServlet.parseInt(request.getParameter("page"), 1));
        Page<Tool> page = toolDao.search(categoryId, keyword, pageNo, PAGE_SIZE);

        request.setAttribute("pageData", page);
        request.setAttribute("categories", categoryDao.findAllWithCount());
        request.setAttribute("currentCat", categoryId);
        request.setAttribute("keyword", keyword);
        request.getRequestDispatcher("/WEB-INF/views/admin/tools.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String action = ToolListServlet.trim(request.getParameter("action"));
        if ("delete".equals(action)) {
            int id = ToolListServlet.parseInt(request.getParameter("id"), 0);
            if (id > 0) {
                toolDao.delete(id);
                OpLog.write(request, "删除工具", "toolId=" + id);
            }
            redirect(request, response, "已删除该工具资源");
            return;
        }

        Tool tool = new Tool();
        tool.setId(ToolListServlet.parseInt(request.getParameter("id"), 0));
        tool.setCategoryId(ToolListServlet.parseInt(request.getParameter("categoryId"), 0));
        tool.setName(ToolListServlet.trim(request.getParameter("name")));
        tool.setDescription(ToolListServlet.trim(request.getParameter("description")));
        tool.setHomepage(ToolListServlet.trim(request.getParameter("homepage")));
        tool.setLanguage(ToolListServlet.trim(request.getParameter("language")));
        tool.setLicense(ToolListServlet.trim(request.getParameter("license")));

        String error = validate(tool);
        if (error == null && toolDao.existsByName(tool.getName(), tool.getId())) {
            error = "工具名称已存在，请勿重复录入";
        }
        if (error != null) {
            request.setAttribute("error", error);
            request.setAttribute("tool", tool);
            request.setAttribute("categories", categoryDao.findAllWithCount());
            request.getRequestDispatcher("/WEB-INF/views/admin/toolForm.jsp").forward(request, response);
            return;
        }

        if (tool.getId() > 0) {
            toolDao.update(tool);
            OpLog.write(request, "修改工具", "toolId=" + tool.getId() + " name=" + tool.getName());
            redirect(request, response, "已保存修改");
        } else {
            toolDao.insert(tool);
            OpLog.write(request, "新增工具", "name=" + tool.getName());
            redirect(request, response, "已新增工具资源");
        }
    }

    private String validate(Tool tool) {
        if (tool.getName().isEmpty()) {
            return "工具名称不能为空";
        }
        if (tool.getName().length() > 128) {
            return "工具名称长度不能超过 128 个字符";
        }
        if (tool.getCategoryId() <= 0 || categoryDao.findById(tool.getCategoryId()) == null) {
            return "请选择有效的工具分类";
        }
        if (tool.getDescription().length() > 1000) {
            return "工具描述不能超过 1000 个字符";
        }
        if (!tool.getHomepage().isEmpty() && !tool.getHomepage().matches("https?://.+")) {
            return "官网地址需要以 http:// 或 https:// 开头";
        }
        return null;
    }

    private void redirect(HttpServletRequest request, HttpServletResponse response, String message)
            throws IOException {
        response.sendRedirect(request.getContextPath() + "/admin/tools?msg="
                + URLEncoder.encode(message, StandardCharsets.UTF_8));
    }
}