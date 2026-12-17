<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"
         import="java.util.*,com.bioinfo.model.*,com.bioinfo.util.Html" %><%
    request.setAttribute("pageTitle", "我的收藏 - 生物信息学工具资源管理平台");
    List<Tool> favoriteList = (List<Tool>) request.getAttribute("favoriteList");
    String ctxPath = request.getContextPath();
%>
<%@ include file="common/header.jsp" %>
<div class="d-flex justify-content-between align-items-center mb-3">
    <h1 class="h4 mb-0">我的收藏</h1>
    <span class="text-muted small">共 <%= favoriteList == null ? 0 : favoriteList.size() %> 个工具</span>
</div>

<% if (favoriteList == null || favoriteList.isEmpty()) { %>
<div class="alert alert-info">
    还没有收藏任何工具，去<a href="<%= ctxPath %>/tools">工具库</a>逛逛吧。
</div>
<% } else { %>
<div class="row g-3">
<% for (Tool tool : favoriteList) { %>
    <div class="col-md-6 col-xl-4">
        <div class="card tool-card h-100">
            <div class="card-body d-flex flex-column">
                <div class="d-flex justify-content-between align-items-start mb-2">
                    <h2 class="h6 card-title mb-0">
                        <a href="<%= ctxPath %>/tool?id=<%= tool.getId() %>"><%= Html.esc(tool.getName()) %></a>
                    </h2>
                    <span class="badge bg-light text-dark border"><%= Html.esc(tool.getCategoryName()) %></span>
                </div>
                <p class="card-text small text-secondary flex-grow-1 mb-2"><%= Html.esc(tool.getDescription()) %></p>
                <div class="meta-line mb-2">收藏于 <%= Html.esc(tool.getCreateTime()) %></div>
                <form method="post" action="<%= ctxPath %>/favorite" class="m-0">
                    <input type="hidden" name="toolId" value="<%= tool.getId() %>">
                    <input type="hidden" name="back" value="<%= ctxPath %>/favorite">
                    <button type="submit" class="btn btn-sm btn-outline-danger w-100">取消收藏</button>
                </form>
            </div>
        </div>
    </div>
<% } %>
</div>
<% } %>
<%@ include file="common/footer.jsp" %>