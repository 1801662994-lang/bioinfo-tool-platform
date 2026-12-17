<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="com.bioinfo.util.Html" %><%
    request.setAttribute("pageTitle", "登录 - 生物信息学工具资源管理平台");
    String error = (String) request.getAttribute("error");
    String redirect = (String) request.getAttribute("redirect");
    if (redirect == null) {
        redirect = "";
    }
    String ctxPath = request.getContextPath();
%>
<%@ include file="common/header.jsp" %>
<div class="card shadow-sm auth-card">
    <div class="card-body p-4">
        <h1 class="h4 mb-3">登录</h1>
<% if (error != null) { %>
        <div class="alert alert-danger py-2"><%= Html.esc(error) %></div>
<% } %>
        <form method="post" action="<%= ctxPath %>/login">
            <input type="hidden" name="redirect" value="<%= Html.esc(redirect) %>">
            <div class="mb-3">
                <label class="form-label" for="username">用户名</label>
                <input class="form-control" id="username" name="username" maxlength="20" required autofocus>
            </div>
            <div class="mb-3">
                <label class="form-label" for="password">密码</label>
                <input class="form-control" id="password" name="password" type="password" maxlength="64" required>
            </div>
            <button class="btn btn-primary w-100" type="submit">登录</button>
        </form>
        <p class="text-muted small mt-3 mb-0">
            还没有账号？<a href="<%= ctxPath %>/register">立即注册</a>
        </p>
    </div>
</div>
<%@ include file="common/footer.jsp" %>