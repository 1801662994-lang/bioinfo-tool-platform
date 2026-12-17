<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"
         import="java.util.*,java.net.URLEncoder,com.bioinfo.model.*,com.bioinfo.util.Html" %><%
    request.setAttribute("pageTitle", "工具管理 - 管理后台");
    Page<Tool> pageData = (Page<Tool>) request.getAttribute("pageData");
    List<Category> categories = (List<Category>) request.getAttribute("categories");
    Integer currentCat = (Integer) request.getAttribute("currentCat");
    String keyword = (String) request.getAttribute("keyword");
    String msg = request.getParameter("msg");
    String ctxPath = request.getContextPath();
%>
<%@ include file="../common/header.jsp" %>
<div class="d-flex justify-content-between align-items-center mb-3">
    <div>
        <h1 class="h4 mb-0">工具资源管理</h1>
        <div class="text-muted small">新增、编辑、删除工具资源；也可检索后定位到具体条目</div>
    </div>
    <div class="d-flex gap-2">
        <a class="btn btn-outline-secondary" href="<%= ctxPath %>/admin/categories">分类管理</a>
        <a class="btn btn-primary" href="<%= ctxPath %>/admin/tools?action=new">新增工具</a>
    </div>
</div>

<% if (msg != null && !msg.isEmpty()) { %>
<div class="alert alert-success py-2"><%= Html.esc(msg) %></div>
<% } %>

<form class="row g-2 mb-3" method="get" action="<%= ctxPath %>/admin/tools">
    <div class="col-md-5">
        <input class="form-control" type="text" name="q" value="<%= Html.esc(keyword) %>" placeholder="按名称或描述检索">
    </div>
    <div class="col-md-4">
        <select class="form-select" name="cat">
            <option value="0">全部分类</option>
<% for (Category category : categories) { %>
            <option value="<%= category.getId() %>" <%= (currentCat != null && currentCat == category.getId()) ? "selected" : "" %>><%= Html.esc(category.getName()) %></option>
<% } %>
        </select>
    </div>
    <div class="col-md-3">
        <button class="btn btn-outline-primary w-100" type="submit">检索</button>
    </div>
</form>

<div class="card shadow-sm">
    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead class="table-light">
            <tr>
                <th style="width:70px">ID</th>
                <th>工具名称</th>
                <th>分类</th>
                <th>语言</th>
                <th>协议</th>
                <th style="width:80px">浏览</th>
                <th style="width:160px">操作</th>
            </tr>
            </thead>
            <tbody>
<% if (pageData.getList().isEmpty()) { %>
            <tr><td colspan="7" class="text-center text-muted py-4">暂无数据</td></tr>
<% } else {
       for (Tool tool : pageData.getList()) { %>
            <tr>
                <td><%= tool.getId() %></td>
                <td>
                    <div class="fw-semibold"><%= Html.esc(tool.getName()) %></div>
                    <div class="text-muted small"><%= Html.esc(tool.getDescription().length() > 40 ? tool.getDescription().substring(0, 40) + "…" : tool.getDescription()) %></div>
                </td>
                <td><%= Html.esc(tool.getCategoryName()) %></td>
                <td><%= Html.esc(tool.getLanguage()) %></td>
                <td><%= Html.esc(tool.getLicense()) %></td>
                <td><%= tool.getViewCount() %></td>
                <td>
                    <a class="btn btn-sm btn-outline-primary" href="<%= ctxPath %>/admin/tools?action=edit&amp;id=<%= tool.getId() %>">编辑</a>
                    <form method="post" action="<%= ctxPath %>/admin/tools" class="d-inline"
                          onsubmit="return confirm('确定删除该工具资源吗？');">
                        <input type="hidden" name="action" value="delete">
                        <input type="hidden" name="id" value="<%= tool.getId() %>">
                        <button type="submit" class="btn btn-sm btn-outline-danger">删除</button>
                    </form>
                </td>
            </tr>
<%     }
   } %>
            </tbody>
        </table>
    </div>
</div>

<div class="d-flex justify-content-between align-items-center mt-3">
    <div class="text-muted small">共 <%= pageData.getTotal() %> 条，第 <%= pageData.getPageNo() %> / <%= pageData.getTotalPages() %> 页</div>
    <nav>
        <ul class="pagination pagination-sm mb-0">
            <li class="page-item <%= pageData.isHasPrev() ? "" : "disabled" %>">
                <a class="page-link" href="<%= ctxPath %>/admin/tools?page=<%= pageData.getPrevPage() %>&amp;cat=<%= currentCat == null ? 0 : currentCat %>&amp;q=<%= URLEncoder.encode(keyword == null ? "" : keyword, "UTF-8") %>">上一页</a>
            </li>
            <li class="page-item <%= pageData.isHasNext() ? "" : "disabled" %>">
                <a class="page-link" href="<%= ctxPath %>/admin/tools?page=<%= pageData.getNextPage() %>&amp;cat=<%= currentCat == null ? 0 : currentCat %>&amp;q=<%= URLEncoder.encode(keyword == null ? "" : keyword, "UTF-8") %>">下一页</a>
            </li>
        </ul>
    </nav>
</div>
<%@ include file="../common/footer.jsp" %>