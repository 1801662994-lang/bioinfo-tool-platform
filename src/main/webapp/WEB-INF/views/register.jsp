<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="com.bioinfo.util.Html" %><%
    request.setAttribute("pageTitle", "注册 - 生物信息学工具资源管理平台");
    String error = (String) request.getAttribute("error");
    String username = (String) request.getAttribute("username");
    if (username == null) {
        username = "";
    }
    String ctxPath = request.getContextPath();
%>
<%@ include file="common/header.jsp" %>
<div class="card shadow-sm auth-card">
    <div class="card-body p-4">
        <h1 class="h4 mb-3">注册账号</h1>
<% if (error != null) { %>
        <div class="alert alert-danger py-2"><%= Html.esc(error) %></div>
<% } %>
        <form method="post" action="<%= ctxPath %>/register">
            <div class="mb-3">
                <label class="form-label" for="username">用户名</label>
                <input class="form-control" id="username" name="username" maxlength="20" required
                       value="<%= Html.esc(username) %>" placeholder="3-20 位字母、数字或下划线">
            </div>
            <div class="mb-3">
                <label class="form-label" for="password">密码</label>
                <input class="form-control" id="password" name="password" type="password" maxlength="64" required
                       placeholder="至少 6 位">
            </div>
            <div class="mb-3">
                <label class="form-label" for="confirm">确认密码</label>
                <input class="form-control" id="confirm" name="confirm" type="password" maxlength="64" required>
            </div>
            <button class="btn btn-primary w-100" type="submit">注册并登录</button>
        </form>
        <p class="text-muted small mt-3 mb-0">
            密码采用 PBKDF2 加盐哈希存储，平台不会保存明文口令。
        </p>
    </div>
</div>
<%@ include file="common/footer.jsp" %>