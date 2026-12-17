<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="com.bioinfo.util.Html" %><%
    request.setAttribute("pageTitle", "页面不存在");
    String message = (String) request.getAttribute("message");
    if (message == null) {
        message = "你访问的页面或资源不存在";
    }
    String ctxPath = request.getContextPath();
%>
<%@ include file="common/header.jsp" %>
<div class="text-center py-5">
    <div class="display-5 text-secondary mb-3">404</div>
    <p class="text-muted"><%= Html.esc(message) %></p>
    <a class="btn btn-primary" href="<%= ctxPath %>/tools">返回工具库</a>
</div>
<%@ include file="common/footer.jsp" %>