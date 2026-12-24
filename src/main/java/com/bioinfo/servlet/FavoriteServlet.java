package com.bioinfo.servlet;

import com.bioinfo.dao.FavoriteDao;
import com.bioinfo.model.User;
import com.bioinfo.util.OpLog;
import com.bioinfo.util.SessionUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

/** 收藏功能：POST 切换收藏状态，GET 查看我的收藏。 */
@WebServlet("/favorite")
public class FavoriteServlet extends HttpServlet {

    private final FavoriteDao favoriteDao = new FavoriteDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User user = SessionUtil.currentUser(request);
        if (user == null) {
            response.sendRedirect(request.getContextPath() + "/login?redirect=/favorite");
            return;
        }
        request.setAttribute("favoriteList", favoriteDao.listByUser(user.getId()));
        request.getRequestDispatcher("/WEB-INF/views/favorites.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws IOException {
        User user = SessionUtil.currentUser(request);
        int toolId = ToolListServlet.parseInt(request.getParameter("toolId"), 0);
        if (user == null) {
            response.sendRedirect(request.getContextPath() + "/login?redirect=/tools");
            return;
        }
        if (toolId <= 0) {
            response.sendRedirect(request.getContextPath() + "/tools");
            return;
        }

        if (favoriteDao.exists(user.getId(), toolId)) {
            favoriteDao.remove(user.getId(), toolId);
            OpLog.write(request, "取消收藏", "toolId=" + toolId);
        } else {
            favoriteDao.add(user.getId(), toolId);
            OpLog.write(request, "收藏工具", "toolId=" + toolId);
        }

        String back = request.getParameter("back");
        if (!isSafeBack(back, request.getContextPath())) {
            back = request.getContextPath() + "/tools";
        }
        response.sendRedirect(back);
    }

    /**
     * 只允许回跳到本站 contextPath 下的普通页面：
     * 挡掉外站地址、协议相对地址、/WEB-INF/ 与 .jsp 内部资源。
     */
    static boolean isSafeBack(String back, String ctx) {
        if (back == null || back.isBlank()) {
            return false;
        }
        String value = back.trim();
        if (value.contains("://") || value.startsWith("//")) {
            return false;
        }
        if (!value.startsWith(ctx + "/")) {
            return false;
        }
        String lower = value.toLowerCase();
        return !lower.contains("/web-inf/") && !lower.contains(".jsp");
    }

    static String encode(String text) {
        return URLEncoder.encode(text, StandardCharsets.UTF_8);
    }
}