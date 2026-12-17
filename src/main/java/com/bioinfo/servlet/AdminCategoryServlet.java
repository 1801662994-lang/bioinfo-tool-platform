package com.bioinfo.servlet;

import com.bioinfo.dao.CategoryDao;
import com.bioinfo.util.OpLog;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

/** 管理后台：分类维护。 */
@WebServlet("/admin/categories")
public class AdminCategoryServlet extends HttpServlet {

    private final CategoryDao categoryDao = new CategoryDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setAttribute("categories", categoryDao.findAllWithCount());
        request.getRequestDispatcher("/WEB-INF/views/admin/categories.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String action = ToolListServlet.trim(request.getParameter("action"));
        int id = ToolListServlet.parseInt(request.getParameter("id"), 0);

        if ("delete".equals(action)) {
            if (id > 0 && categoryDao.countTools(id) == 0) {
                categoryDao.delete(id);
                OpLog.write(request, "删除分类", "categoryId=" + id);
                redirect(request, response, "已删除该分类");
            } else {
                redirect(request, response, "该分类下还有工具，无法删除");
            }
            return;
        }

        String name = ToolListServlet.trim(request.getParameter("name"));
        String description = ToolListServlet.trim(request.getParameter("description"));
        int sort = ToolListServlet.parseInt(request.getParameter("sort"), 0);
        if (name.isEmpty()) {
            redirect(request, response, "分类名称不能为空");
            return;
        }
        if (description.length() > 255) {
            description = description.substring(0, 255);
        }

        if (id > 0) {
            categoryDao.update(id, name, description, sort);
            OpLog.write(request, "修改分类", "categoryId=" + id);
            redirect(request, response, "已保存分类修改");
        } else {
            categoryDao.insert(name, description, sort);
            OpLog.write(request, "新增分类", "name=" + name);
            redirect(request, response, "已新增分类");
        }
    }

    private void redirect(HttpServletRequest request, HttpServletResponse response, String message)
            throws IOException {
        response.sendRedirect(request.getContextPath() + "/admin/categories?msg="
                + URLEncoder.encode(message, StandardCharsets.UTF_8));
    }
}