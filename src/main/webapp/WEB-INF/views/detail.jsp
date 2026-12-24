<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"
         import="java.util.*,com.bioinfo.model.*,com.bioinfo.util.Html,com.bioinfo.util.DeployKit" %><%
    Tool tool = (Tool) request.getAttribute("tool");
    String pkgName   = DeployKit.packageName(tool);
    String condaCmd  = DeployKit.condaCommand(tool);
    String dockerCmd = DeployKit.dockerCommand(tool);
    String sourceCmd = DeployKit.sourceCommand(tool);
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
                    <div class="text-end">
                        <span class="badge bg-primary-subtle text-primary border d-block mb-1">浏览 <%= tool.getViewCount() %></span>
                        <span class="badge bg-warning-subtle text-warning-emphasis border d-block mb-1">收藏 <%= tool.getFavoriteCount() %></span>
                        <span class="badge bg-success-subtle text-success-emphasis border d-block">部署 <%= tool.getDeployCount() %></span>
                    </div>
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

                <div class="d-flex gap-2 flex-wrap">
                    <form method="post" action="<%= ctxPath %>/favorite" class="m-0">
                        <input type="hidden" name="toolId" value="<%= tool.getId() %>">
                        <input type="hidden" name="back" value="<%= ctxPath %>/tool?id=<%= tool.getId() %>">
                        <button type="submit" class="btn <%= isFav ? "btn-warning" : "btn-outline-warning" %>">
                            <%= isFav ? "取消收藏" : "收藏该工具" %>
                        </button>
                    </form>
                    <button type="button" class="btn btn-success" data-bs-toggle="modal" data-bs-target="#deployModal">
                        一键部署到本地
                    </button>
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
<!-- 一键部署到本地 -->
<div class="modal fade" id="deployModal" tabindex="-1" aria-labelledby="deployModalLabel" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-scrollable">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title" id="deployModalLabel">
                    把 <%= Html.esc(tool.getName()) %> 部署到我的电脑
                </h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="关闭"></button>
            </div>
            <div class="modal-body">
                <p class="text-secondary small mb-3">
                    三种方式任选其一：复制命令在自己终端执行，或下载部署包解压后一键运行。
                    本平台只负责生成安装脚本，不会连接、也不会操作你的电脑。
                </p>

                <ul class="nav nav-tabs" role="tablist">
                    <li class="nav-item" role="presentation">
                        <button class="nav-link active" type="button" data-bs-toggle="tab" data-bs-target="#tab-conda" role="tab">Conda（推荐）</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" type="button" data-bs-toggle="tab" data-bs-target="#tab-docker" role="tab">Docker</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" type="button" data-bs-toggle="tab" data-bs-target="#tab-source" role="tab">源码编译</button>
                    </li>
                </ul>

                <div class="tab-content pt-3">
                    <div class="tab-pane fade show active" id="tab-conda" role="tabpanel">
                        <p class="small text-secondary mb-2">
                            装进独立环境 <code><%= Html.esc(pkgName) %></code>，不影响系统里已有的软件。本机需要先有 conda（没有就装 Miniconda）。
                        </p>
                        <pre class="deploy-cmd"><code id="cmd-conda"><%= Html.esc(condaCmd) %></code></pre>
                        <button type="button" class="btn btn-sm btn-outline-secondary" data-copy="cmd-conda">复制命令</button>
                    </div>

                    <div class="tab-pane fade" id="tab-docker" role="tabpanel">
                        <p class="small text-secondary mb-2">
                            用容器运行，本机只需要 Docker，不必安装任何科学计算依赖。下载部署包后在该目录执行下面两条命令。
                        </p>
                        <pre class="deploy-cmd"><code id="cmd-docker"><%= Html.esc(dockerCmd) %></code></pre>
                        <button type="button" class="btn btn-sm btn-outline-secondary" data-copy="cmd-docker">复制命令</button>
                    </div>

                    <div class="tab-pane fade" id="tab-source" role="tabpanel">
                        <p class="small text-secondary mb-2">
                            从官方仓库拉源码自行编译，适合要改代码或指定编译参数的情况，依赖需按仓库说明准备。
                        </p>
                        <pre class="deploy-cmd"><code id="cmd-source"><%= Html.esc(sourceCmd) %></code></pre>
                        <button type="button" class="btn btn-sm btn-outline-secondary" data-copy="cmd-source">复制命令</button>
                    </div>
                </div>

                <div class="alert alert-light border small mt-3 mb-0">
                    <strong>下载包里包含：</strong>
                    <code>install.sh</code>（Linux/macOS）、<code>install.ps1</code>（Windows）、
                    <code>environment.yml</code>、<code>Dockerfile</code>、<code>docker-compose.yml</code>、
                    <code>README.md</code>，三种方式都在里面，按需取用。
                </div>
            </div>
            <div class="modal-footer">
                <a class="btn btn-success" href="<%= ctxPath %>/deploy?id=<%= tool.getId() %>">
                    下载完整部署包（.zip）
                </a>
                <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">关闭</button>
            </div>
        </div>
    </div>
</div>

<script>
document.addEventListener('click', function (e) {
    var btn = e.target.closest('[data-copy]');
    if (!btn) { return; }
    var box = document.getElementById(btn.getAttribute('data-copy'));
    if (!box) { return; }
    var original = btn.textContent;
    function done() {
        btn.textContent = '已复制';
        setTimeout(function () { btn.textContent = original; }, 1500);
    }
    function fallback() {
        var range = document.createRange();
        range.selectNode(box);
        var sel = window.getSelection();
        sel.removeAllRanges();
        sel.addRange(range);
        try { document.execCommand('copy'); done(); } catch (err) { }
        sel.removeAllRanges();
    }
    if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(box.innerText).then(done, fallback);
    } else {
        fallback();
    }
});
</script>
<%@ include file="common/footer.jsp" %>