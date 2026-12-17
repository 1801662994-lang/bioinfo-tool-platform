<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"
         import="java.util.*,com.bioinfo.model.*,com.bioinfo.util.Html" %><%
    Tool tool = (Tool) request.getAttribute("tool");
    List<Category> categories = (List<Category>) request.getAttribute("categories");
    String error = (String) request.getAttribute("error");
    boolean editing = tool.getId() > 0;
    request.setAttribute("pageTitle", (editing ? "编辑工具" : "新增工具") + " - 管理后台");
    String ctxPath = request.getContextPath();
%>
<%@ include file="../common/header.jsp" %>
<nav aria-label="breadcrumb">
    <ol class="breadcrumb small">
        <li class="breadcrumb-item"><a href="<%= ctxPath %>/admin/tools">工具管理</a></li>
        <li class="breadcrumb-item active"><%= editing ? "编辑工具" : "新增工具" %></li>
    </ol>
</nav>

<div class="card shadow-sm">
    <div class="card-body">
        <h1 class="h5 mb-3"><%= editing ? "编辑工具资源" : "新增工具资源" %></h1>
<% if (error != null) { %>
        <div class="alert alert-danger py-2"><%= Html.esc(error) %></div>
<% } %>
        <form method="post" action="<%= ctxPath %>/admin/tools">
            <input type="hidden" name="action" value="save">
            <input type="hidden" name="id" value="<%= tool.getId() %>">
            <div class="row g-3">
                <div class="col-md-6">
                    <label class="form-label" for="name">工具名称 <span class="text-danger">*</span></label>
                    <input class="form-control" id="name" name="name" maxlength="128" required
                           value="<%= Html.esc(tool.getName()) %>" placeholder="例如 BWA">
                </div>
                <div class="col-md-6">
                    <label class="form-label" for="categoryId">所属分类 <span class="text-danger">*</span></label>
                    <select class="form-select" id="categoryId" name="categoryId" required>
                        <option value="">请选择分类</option>
<% for (Category category : categories) { %>
                        <option value="<%= category.getId() %>" <%= tool.getCategoryId() == category.getId() ? "selected" : "" %>><%= Html.esc(category.getName()) %></option>
<% } %>
                    </select>
                </div>
                <div class="col-12">
                    <label class="form-label" for="description">工具描述</label>
                    <textarea class="form-control" id="description" name="description" rows="4" maxlength="1000"
                              placeholder="一句话说明该工具的主要用途"><%= Html.esc(tool.getDescription()) %></textarea>
                </div>
                <div class="col-md-6">
                    <label class="form-label" for="homepage">项目地址</label>
                    <input class="form-control" id="homepage" name="homepage" maxlength="255"
                           value="<%= Html.esc(tool.getHomepage()) %>" placeholder="https://github.com/xxx/yyy">
                </div>
                <div class="col-md-3">
                    <label class="form-label" for="language">开发语言</label>
                    <input class="form-control" id="language" name="language" maxlength="64"
                           value="<%= Html.esc(tool.getLanguage()) %>" placeholder="例如 Python">
                </div>
                <div class="col-md-3">
                    <label class="form-label" for="license">开源协议</label>
                    <input class="form-control" id="license" name="license" maxlength="64"
                           value="<%= Html.esc(tool.getLicense()) %>" placeholder="例如 MIT">
                </div>
            </div>
            <div class="mt-4 d-flex gap-2">
                <button class="btn btn-primary" type="submit">保存</button>
                <a class="btn btn-outline-secondary" href="<%= ctxPath %>/admin/tools">返回列表</a>
            </div>
        </form>
    </div>
</div>
<%@ include file="../common/footer.jsp" %>