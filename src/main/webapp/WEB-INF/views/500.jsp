<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" isErrorPage="true" %><%
    request.setAttribute("pageTitle", "服务器内部错误");
    String ctxPath = request.getContextPath();
%>
<%@ include file="common/header.jsp" %>
<div class="text-center py-5">
    <div class="display-5 text-danger mb-3">500</div>
    <p class="text-muted">服务器处理请求时发生异常，请稍后重试或联系管理员。</p>
    <a class="btn btn-primary" href="<%= ctxPath %>/tools">返回工具库</a>
</div>
<%@ include file="common/footer.jsp" %>