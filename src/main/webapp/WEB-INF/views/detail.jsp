<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"
         import="java.util.*,com.bioinfo.model.*,com.bioinfo.util.Html" %><%
    Tool tool = (Tool) request.getAttribute("tool");
    Boolean favored = (Boolean) request.getAttribute("favored");
    List<Tool> relatedTools = (List<Tool>) request.getAttribute("relatedTools");
    request.setAttribute("pageTitle", tool.getName() + " - 工具详情");
    String ctxPath = request.getContextPath();
    Boolean isFav = Boolean.TRUE.equals(favored);
%>
<%@ include file="common/header.jsp" %>
<nav aria-label="breadcrumb">
    <ol class="breadcrumb small">
        <li class="breadcrumb-item"><a href="<%= ctxPath %>/tools">工具库</a></li>
        <li class="breadcrumb-item"><a href="<%= ctxPath %>/tools?cat=<%= tool.getCategoryId() %>"><%= Html.esc(tool.getCategoryName()) %></a></li>
        <li class="breadcrumb-item active"><%= Html.esc(tool.getName()) %></li>
    </ol>
</nav>

<div class="row g-4">
    <div class="col-lg-8">
        <div class="card shadow-sm">
            <div class="card-body">
                <div class="d-flex justify-content-between align-items-start mb-3">
                    <div>
                        <h1 class="h3 mb-1"><%= Html.esc(tool.getName()) %></h1>
                        <div class="meta-line">
                            分类：<%= Html.esc(tool.getCategoryName()) %> ·
                            语言：<%= Html.esc(tool.getLanguage().isEmpty() ? "未标注" : tool.getLanguage()) %> ·
                            协议：<%= Html.esc(tool.getLicense().isEmpty() ? "未标注" : tool.getLicense()) %>
                        </div>
                    </div>
                    <span class="badge bg-primary-subtle text-primary border">浏览 <%= tool.getViewCount() %></span>
                </div>

                <p class="detail-desc"><%= Html.esc(tool.getDescription()) %></p>

                <dl class="row small text-secondary mb-4">
                    <dt class="col-sm-3">项目地址</dt>
                    <dd class="col-sm-9">
<% if (tool.getHomepage() != null && !tool.getHomepage().isEmpty()) { %>
                        <a href="<%= Html.esc(tool.getHomepage()) %>" target="_blank" rel="noopener noreferrer"><%= Html.esc(tool.getHomepage()) %></a>
<% } else { %>未提供<% } %>
                    </dd>
                    <dt class="col-sm-3">录入时间</dt>
                    <dd class="col-sm-9"><%= Html.esc(tool.getCreateTime()) %></dd>
                </dl>

                <div class="d-flex gap-2">
                    <form method="post" action="<%= ctxPath %>/favorite" class="m-0">
                        <input type="hidden" name="toolId" value="<%= tool.getId() %>">
                        <input type="hidden" name="back" value="<%= ctxPath %>/tool?id=<%= tool.getId() %>">
                        <button type="submit" class="btn <%= isFav ? "btn-warning" : "btn-outline-warning" %>">
                            <%= isFav ? "取消收藏" : "收藏该工具" %>
                        </button>
                    </form>
                    <a class="btn btn-outline-primary" href="<%= ctxPath %>/tools">返回列表</a>
                </div>
            </div>
        </div>
    </div>

    <aside class="col-lg-4">
        <div class="card shadow-sm">
            <div class="card-header bg-white fw-semibold">同类工具推荐</div>
            <div class="list-group list-group-flush">
<% if (relatedTools == null || relatedTools.isEmpty()) { %>
                <div class="list-group-item text-muted small">该分类下暂无其他工具</div>
<% } else {
       for (Tool related : relatedTools) { %>
                <a class="list-group-item list-group-item-action" href="<%= ctxPath %>/tool?id=<%= related.getId() %>">
                    <div class="fw-semibold small"><%= Html.esc(related.getName()) %></div>
                    <div class="text-muted small"><%= Html.esc(related.getLanguage()) %> · 浏览 <%= related.getViewCount() %></div>
                </a>
<%     }
   } %>
            </div>
        </div>
    </aside>
</div>
<%@ include file="common/footer.jsp" %>