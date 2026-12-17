<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"
         import="java.util.*,com.bioinfo.model.*,com.bioinfo.util.Html" %><%
    request.setAttribute("pageTitle", "分类管理 - 管理后台");
    List<Category> categories = (List<Category>) request.getAttribute("categories");
    String msg = request.getParameter("msg");
    String ctxPath = request.getContextPath();
%>
<%@ include file="../common/header.jsp" %>
<div class="d-flex justify-content-between align-items-center mb-3">
    <div>
        <h1 class="h4 mb-0">分类管理</h1>
        <div class="text-muted small">分类下有工具时不允许删除，避免出现孤立数据</div>
    </div>
    <a class="btn btn-outline-secondary" href="<%= ctxPath %>/admin/tools">返回工具管理</a>
</div>

<% if (msg != null && !msg.isEmpty()) { %>
<div class="alert alert-info py-2"><%= Html.esc(msg) %></div>
<% } %>

<div class="row g-4">
    <div class="col-lg-7">
        <div class="card shadow-sm">
            <div class="table-responsive">
                <table class="table table-hover align-middle mb-0">
                    <thead class="table-light">
                    <tr><th>ID</th><th>分类名称</th><th>说明</th><th>排序</th><th>工具数</th><th style="width:90px">操作</th></tr>
                    </thead>
                    <tbody>
<% for (Category category : categories) { %>
                    <tr>
                        <td><%= category.getId() %></td>
                        <td class="fw-semibold"><%= Html.esc(category.getName()) %></td>
                        <td class="text-muted small"><%= Html.esc(category.getDescription()) %></td>
                        <td><%= category.getSort() %></td>
                        <td><%= category.getToolCount() %></td>
                        <td>
                            <form method="post" action="<%= ctxPath %>/admin/categories" class="m-0"
                                  onsubmit="return confirm('确定删除该分类吗？');">
                                <input type="hidden" name="action" value="delete">
                                <input type="hidden" name="id" value="<%= category.getId() %>">
                                <button type="submit" class="btn btn-sm btn-outline-danger"
                                        <%= category.getToolCount() > 0 ? "disabled" : "" %>>删除</button>
                            </form>
                        </td>
                    </tr>
<% } %>
                    </tbody>
                </table>
            </div>
        </div>
    </div>

    <div class="col-lg-5">
        <div class="card shadow-sm">
            <div class="card-header bg-white fw-semibold">新增分类</div>
            <div class="card-body">
                <form method="post" action="<%= ctxPath %>/admin/categories">
                    <input type="hidden" name="action" value="save">
                    <div class="mb-3">
                        <label class="form-label" for="name">分类名称</label>
                        <input class="form-control" id="name" name="name" maxlength="64" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label" for="description">分类说明</label>
                        <input class="form-control" id="description" name="description" maxlength="255">
                    </div>
                    <div class="mb-3">
                        <label class="form-label" for="sort">排序号（越小越靠前）</label>
                        <input class="form-control" id="sort" name="sort" type="number" value="0">
                    </div>
                    <button class="btn btn-primary w-100" type="submit">新增分类</button>
                </form>
            </div>
        </div>
    </div>
</div>
<%@ include file="../common/footer.jsp" %>