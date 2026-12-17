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
import java.io.IOException;

/** 注册：用户名 3-20 位，密码至少 6 位，入库前加盐哈希。 */
@WebServlet("/register")
public class RegisterServlet extends HttpServlet {

    private final UserDao userDao = new UserDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.getRequestDispatcher("/WEB-INF/views/register.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String username = ToolListServlet.trim(request.getParameter("username"));
        String password = request.getParameter("password");
        String confirm = request.getParameter("confirm");

        String error = null;
        if (!username.matches("[A-Za-z0-9_]{3,20}")) {
            error = "用户名需为 3-20 位字母、数字或下划线";
        } else if (password == null || password.length() < 6) {
            error = "密码长度至少 6 位";
        } else if (!password.equals(confirm)) {
            error = "两次输入的密码不一致";
        } else if (userDao.exists(username)) {
            error = "该用户名已被注册";
        }

        if (error != null) {
            request.setAttribute("error", error);
            request.setAttribute("username", username);
            request.getRequestDispatcher("/WEB-INF/views/register.jsp").forward(request, response);
            return;
        }

        userDao.insert(username, PasswordUtil.hash(password), "user");
        User user = userDao.findByUsername(username);
        request.getSession(true).setAttribute("loginUser", user);
        OpLog.write(request, "用户注册", "username=" + username);
        response.sendRedirect(request.getContextPath() + "/tools");
    }
}