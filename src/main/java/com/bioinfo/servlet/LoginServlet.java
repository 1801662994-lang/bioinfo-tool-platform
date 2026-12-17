package com.bioinfo.servlet;

import com.bioinfo.dao.UserDao;
import com.bioinfo.model.User;
import com.bioinfo.util.OpLog;
import com.bioinfo.util.PasswordUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;

/** 登录：口令用 PBKDF2 哈希校验，登录成功写业务日志。 */
@WebServlet("/login")
public class LoginServlet extends HttpServlet {

    private final UserDao userDao = new UserDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setAttribute("redirect", safeRedirect(request, request.getParameter("redirect")));
        request.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String username = ToolListServlet.trim(request.getParameter("username"));
        String password = request.getParameter("password");
        String redirect = safeRedirect(request, request.getParameter("redirect"));

        if (username.isEmpty() || password == null || password.isEmpty()) {
            request.setAttribute("error", "请输入用户名和密码");
            request.setAttribute("redirect", redirect);
            request.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(request, response);
            return;
        }

        User user = userDao.findByUsername(username);
        if (user == null || !PasswordUtil.verify(password, user.getPasswordHash())) {
            OpLog.write(request, "登录失败", "username=" + username);
            request.setAttribute("error", "用户名或密码不正确");
            request.setAttribute("redirect", redirect);
            request.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(request, response);
            return;
        }

        HttpSession session = request.getSession(true);
        session.setAttribute("loginUser", user);
        OpLog.write(request, "登录成功", "username=" + username);
        response.sendRedirect(redirect.isEmpty() ? request.getContextPath() + "/tools" : redirect);
    }

    /** 只接受站内相对路径，避免被利用跳转到外部站点。 */
    private String safeRedirect(HttpServletRequest request, String target) {
        if (target == null || target.isBlank()) {
            return "";
        }
        String value = target.trim();
        if (value.contains("://") || value.startsWith("//")) {
            return "";
        }
        if (value.startsWith(request.getContextPath() + "/")) {
            return value;
        }
        return request.getContextPath() + (value.startsWith("/") ? value : "/" + value);
    }
}