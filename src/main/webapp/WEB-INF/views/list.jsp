<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"
         import="java.util.*,java.net.URLEncoder,com.bioinfo.model.*,com.bioinfo.util.Html" %><%!
    private String cut(String text, int max) {
        if (text == null) {
            return "";
        }
        return text.length() <= max ? text : text.substring(0, max) + "…";
    }
%><%
    request.setAttribute("pageTitle", "工具库 - 生物信息学工具资源管理平台");
    Page<Tool> pageData = (Page<Tool>) request.getAttribute("pageData");
    List<Category> categories = (List<Category>) request.getAttribute("categories");
    Integer currentCat = (Integer) request.getAttribute("currentCat");
    String keyword = (String) request.getAttribute("keyword");
    Set<Integer> favoriteIds = (Set<Integer>) request.getAttribute("favoriteIds");
    long totalTools = request.getAttribute("totalTools") == null ? 0 : (Long) request.getAttribute("totalTools");
    String ctxPath = request.getContextPath();
    String kwEncoded = (keyword == null || keyword.isEmpty()) ? "" : URLEncoder.encode(keyword, "UTF-8");
    String sort = (String) request.getAttribute("sort");
    if (sort == null || sort.isEmpty()) {
        sort = "new";
    }
    // 除 page 之外的公共查询串，统一以 & 开头，供排序与分页复用
    String qsCommon = "";
    if (currentCat != null && currentCat > 0) {
        qsCommon += "&amp;cat=" + currentCat;
    }
    if (!kwEncoded.isEmpty()) {
        qsCommon += "&amp;q=" + kwEncoded;
    }
    String qsSort = "new".equals(sort) ? "" : "&amp;sort=" + sort;
    // 当前地址由 Servlet 在 forward 前算好；forward 之后 getRequestURI() 会变成内部 JSP 路径
    String currentUrl = (String) request.getAttribute("currentUrl");
    if (currentUrl == null || currentUrl.isEmpty()) {
        currentUrl = ctxPath + "/tools";
    }
%>
<%@ include file="common/header.jsp" %>
<section class="hero mb-4">
    <h1 class="h3 mb-2">生物信息学工具资源管理平台</h1>
    <p class="mb-3 opacity-75">收录 <%= totalTools %> 个常用生物信息学分析工具，按流程分类浏览、关键词检索、登录后可收藏。</p>
    <form class="row g-2" method="get" action="<%= ctxPath %>/tools">
        <div class="col-md-8">
            <input class="form-control form-control-lg" type="text" name="q" value="<%= Html.esc(keyword) %>"
                   placeholder="输入工具名称或功能关键词，例如：组装、变异检测、AlphaFold">
        </div>
        <% if (currentCat != null && currentCat > 0) { %>
        <input type="hidden" name="cat" value="<%= currentCat %>">
        <% } %>
        <% if (!"new".equals(sort)) { %>
        <input type="hidden" name="sort" value="<%= Html.esc(sort) %>">
        <% } %>
        <div class="col-md-4">
            <button class="btn btn-light btn-lg w-100 text-primary fw-semibold" type="submit">搜索工具</button>
        </div>
    </form>
</section>

<div class="row g-4">
    <aside class="col-lg-3">
        <div class="card shadow-sm">
            <div class="card-header bg-white fw-semibold">工具分类</div>
            <div class="list-group list-group-flush">
                <a class="list-group-item list-group-item-action category-link <%= (currentCat == null || currentCat == 0) ? "active" : "" %>"
                   href="<%= ctxPath %>/tools<%= kwEncoded.isEmpty() ? "" : "?q=" + kwEncoded %>">
                    <span>全部分类</span><span class="badge bg-secondary"><%= totalTools %></span>
                </a>
<% for (Category category : categories) { %>
                <a class="list-group-item list-group-item-action category-link <%= (currentCat != null && currentCat == category.getId()) ? "active" : "" %>"
                   href="<%= ctxPath %>/tools?cat=<%= category.getId() %><%= kwEncoded.isEmpty() ? "" : "&amp;q=" + kwEncoded %>"
                   title="<%= Html.esc(category.getDescription()) %>">
                    <span><%= Html.esc(category.getName()) %></span>
                    <span class="badge bg-secondary"><%= category.getToolCount() %></span>
                </a>
<% } %>
            </div>
        </div>
    </aside>

    <section class="col-lg-9">
        <div class="d-flex justify-content-between align-items-center mb-3 flex-wrap gap-2">
            <div class="text-muted small">
                共 <strong><%= pageData.getTotal() %></strong> 条结果，
                当前第 <%= pageData.getPageNo() %> / <%= pageData.getTotalPages() %> 页
                <%= keyword == null || keyword.isEmpty() ? "" : "，关键词：" + Html.esc(keyword) %>
            </div>
            <div class="d-flex align-items-center gap-2 flex-wrap">
                <span class="text-muted small">排序</span>
                <div class="btn-group btn-group-sm" role="group" aria-label="排序方式">
                    <a class="btn btn-outline-secondary <%= "new".equals(sort) ? "active" : "" %>"
                       href="<%= ctxPath %>/tools?sort=new<%= qsCommon %>">最新</a>
                    <a class="btn btn-outline-secondary <%= "view".equals(sort) ? "active" : "" %>"
                       href="<%= ctxPath %>/tools?sort=view<%= qsCommon %>">最多浏览</a>
                    <a class="btn btn-outline-secondary <%= "favorite".equals(sort) ? "active" : "" %>"
                       href="<%= ctxPath %>/tools?sort=favorite<%= qsCommon %>">最多收藏</a>
                    <a class="btn btn-outline-secondary <%= "deploy".equals(sort) ? "active" : "" %>"
                       href="<%= ctxPath %>/tools?sort=deploy<%= qsCommon %>">最多部署</a>
                </div>
                <a class="btn btn-sm btn-outline-secondary" href="<%= ctxPath %>/tools">重置筛选</a>
            </div>
        </div>

<% if (pageData.getList().isEmpty()) { %>
        <div class="alert alert-warning">没有找到匹配的工具，试试更换关键词或切换分类。</div>
<% } else { %>
        <div class="row g-3">
<% for (Tool tool : pageData.getList()) { %>
            <div class="col-md-6 col-xl-4">
                <div class="card tool-card h-100">
                    <div class="card-body d-flex flex-column">
                        <div class="d-flex justify-content-between align-items-start mb-2">
                            <h2 class="h6 card-title mb-0">
                                <a href="<%= ctxPath %>/tool?id=<%= tool.getId() %>"><%= Html.esc(tool.getName()) %></a>
                            </h2>
                            <span class="badge bg-light text-dark border"><%= Html.esc(tool.getCategoryName()) %></span>
                        </div>
                        <p class="card-text small text-secondary flex-grow-1 mb-2">
                            <%= Html.esc(cut(tool.getDescription(), 96)) %>
                        </p>
                        <div class="meta-line mb-2">
                            语言：<%= Html.esc(tool.getLanguage().isEmpty() ? "未标注" : tool.getLanguage()) %>
                            · 协议：<%= Html.esc(tool.getLicense().isEmpty() ? "未标注" : tool.getLicense()) %>
                        </div>
                        <div class="d-flex gap-1 flex-wrap mb-2">
                            <span class="badge bg-light text-dark border">浏览 <%= tool.getViewCount() %></span>
                            <span class="badge bg-light text-dark border">收藏 <%= tool.getFavoriteCount() %></span>
                            <span class="badge bg-light text-dark border">部署 <%= tool.getDeployCount() %></span>
                        </div>
                        <div class="d-flex gap-2">
                            <a class="btn btn-sm btn-outline-primary"
                               href="<%= ctxPath %>/tool?id=<%= tool.getId() %>">详情</a>
<% if (tool.getHomepage() != null && !tool.getHomepage().isEmpty()) { %>
                            <a class="btn btn-sm btn-outline-secondary" target="_blank" rel="noopener noreferrer"
                               href="<%= Html.esc(tool.getHomepage()) %>">官网</a>
<% } %>
                            <form method="post" action="<%= ctxPath %>/favorite" class="ms-auto m-0">
                                <input type="hidden" name="toolId" value="<%= tool.getId() %>">
                                <input type="hidden" name="back" value="<%= Html.esc(currentUrl) %>">
                                <button type="submit" class="btn btn-sm <%= favoriteIds.contains(tool.getId()) ? "btn-warning" : "btn-outline-warning" %>">
                                    <%= favoriteIds.contains(tool.getId()) ? "已收藏" : "收藏" %>
                                </button>
                            </form>
                        </div>
                    </div>
                </div>
            </div>
<% } %>
        </div>

        <nav class="mt-4">
            <ul class="pagination justify-content-center">
                <li class="page-item <%= pageData.isHasPrev() ? "" : "disabled" %>">
                    <a class="page-link" href="<%= ctxPath %>/tools?page=<%= pageData.getPrevPage() %><%= qsCommon %><%= qsSort %>">上一页</a>
                </li>
<% int startPage = Math.max(1, pageData.getPageNo() - 2);
   int endPage = Math.min(pageData.getTotalPages(), startPage + 4);
   startPage = Math.max(1, endPage - 4);
   for (int i = startPage; i <= endPage; i++) { %>
                <li class="page-item <%= i == pageData.getPageNo() ? "active" : "" %>">
                    <a class="page-link" href="<%= ctxPath %>/tools?page=<%= i %><%= qsCommon %><%= qsSort %>"><%= i %></a>
                </li>
<% } %>
                <li class="page-item <%= pageData.isHasNext() ? "" : "disabled" %>">
                    <a class="page-link" href="<%= ctxPath %>/tools?page=<%= pageData.getNextPage() %><%= qsCommon %><%= qsSort %>">下一页</a>
                </li>
            </ul>
        </nav>
<% } %>
    </section>
</div>
<%@ include file="common/footer.jsp" %>