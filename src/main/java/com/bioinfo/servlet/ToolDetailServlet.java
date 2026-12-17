package com.bioinfo.servlet;

import com.bioinfo.dao.FavoriteDao;
import com.bioinfo.dao.ToolDao;
import com.bioinfo.model.Tool;
import com.bioinfo.model.User;
import com.bioinfo.util.SessionUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;

/** 工具详情页。 */
@WebServlet("/tool")
public class ToolDetailServlet extends HttpServlet {

    private final ToolDao toolDao = new ToolDao();
    private final FavoriteDao favoriteDao = new FavoriteDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        int id = ToolListServlet.parseInt(request.getParameter("id"), 0);
        if (id <= 0) {
            response.sendRedirect(request.getContextPath() + "/tools");
            return;
        }
        Tool tool = toolDao.findById(id);
        if (tool == null) {
            response.setStatus(HttpServletResponse.SC_NOT_FOUND);
            request.setAttribute("message", "工具资源不存在或已被删除");
            request.getRequestDispatcher("/WEB-INF/views/404.jsp").forward(request, response);
            return;
        }
        toolDao.increaseView(id);

        User user = SessionUtil.currentUser(request);
        boolean favored = user != null && favoriteDao.exists(user.getId(), id);

        request.setAttribute("tool", tool);
        request.setAttribute("relatedTools", toolDao.findRelated(tool.getCategoryId(), id, 5));
        request.setAttribute("favored", favored);
        request.getRequestDispatcher("/WEB-INF/views/detail.jsp").forward(request, response);
    }
}