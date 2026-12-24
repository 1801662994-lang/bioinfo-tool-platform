package com.bioinfo.servlet;

import com.bioinfo.dao.ToolDao;
import com.bioinfo.model.Tool;
import com.bioinfo.util.DeployKit;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * 一键部署包下载。
 * GET /deploy?id=1  →  返回 <工具名>-deploy.zip，含 install.sh / install.ps1 /
 * environment.yml / Dockerfile / docker-compose.yml / README.md。
 * 只生成文件，不在服务器上执行任何安装动作。
 */
@WebServlet("/deploy")
public class DeployServlet extends HttpServlet {

    private final ToolDao toolDao = new ToolDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        int id = parseId(request.getParameter("id"));
        Tool tool = id > 0 ? toolDao.findById(id) : null;
        if (tool == null) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND, "工具不存在");
            return;
        }

        byte[] zip = DeployKit.buildZip(tool);
        toolDao.increaseDeploy(tool.getId());
        String fileName = DeployKit.packageName(tool) + "-deploy.zip";

        response.setContentType("application/zip");
        response.setHeader("Content-Disposition", "attachment; filename=\"" + fileName + "\"");
        response.setHeader("X-Content-Type-Options", "nosniff");
        response.setContentLength(zip.length);
        response.getOutputStream().write(zip);
        response.getOutputStream().flush();
    }

    private int parseId(String raw) {
        if (raw == null || raw.isBlank()) {
            return 0;
        }
        try {
            return Integer.parseInt(raw.trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }
}
