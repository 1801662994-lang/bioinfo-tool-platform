<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="com.bioinfo.model.User,com.bioinfo.util.SessionUtil,com.bioinfo.util.Html" %><%
    String ctx = request.getContextPath();
    User loginUser = SessionUtil.currentUser(request);
    String pageTitle = (String) request.getAttribute("pageTitle");
    if (pageTitle == null) {
        pageTitle = "生物信息学工具资源管理平台";
    }
%><!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><%= Html.esc(pageTitle) %></title>
    <link rel="stylesheet" href="<%= ctx %>/css/bootstrap.min.css">
    <link rel="stylesheet" href="<%= ctx %>/css/style.css">
</head>
<body class="bg-light">
<nav class="navbar navbar-expand-lg navbar-dark bg-primary shadow-sm">
    <div class="container">
        <a class="navbar-brand" href="<%= ctx %>/tools">BioTools 资源管理平台</a>
        <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#mainNav">
            <span class="navbar-toggler-icon"></span>
        </button>
        <div class="collapse navbar-collapse" id="mainNav">
            <ul class="navbar-nav me-auto">
                <li class="nav-item"><a class="nav-link" href="<%= ctx %>/tools">工具库</a></li>
                <li class="nav-item"><a class="nav-link" href="<%= ctx %>/favorite">我的收藏</a></li>
<% if (loginUser != null && loginUser.isAdmin()) { %>
                <li class="nav-item"><a class="nav-link" href="<%= ctx %>/admin/tools">管理后台</a></li>
<% } %>
            </ul>
            <ul class="navbar-nav">
<% if (loginUser == null) { %>
                <li class="nav-item"><a class="nav-link" href="<%= ctx %>/login">登录</a></li>
                <li class="nav-item"><a class="nav-link" href="<%= ctx %>/register">注册</a></li>
<% } else { %>
                <li class="nav-item"><span class="navbar-text me-3">你好，<%= Html.esc(loginUser.getUsername()) %><%= loginUser.isAdmin() ? "（管理员）" : "" %></span></li>
                <li class="nav-item"><a class="nav-link" href="<%= ctx %>/logout">退出</a></li>
<% } %>
            </ul>
        </div>
    </div>
</nav>
<main class="container py-4">