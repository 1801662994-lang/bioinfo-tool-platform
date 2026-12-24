package com.bioinfo.servlet;

import com.bioinfo.dao.CategoryDao;
import com.bioinfo.dao.FavoriteDao;
import com.bioinfo.dao.ToolDao;
import com.bioinfo.model.Page;
import com.bioinfo.model.Tool;
import com.bioinfo.model.User;
import com.bioinfo.util.SessionUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Collections;
import java.util.Set;

/** 首页 / 工具列表：分类浏览 + 关键词检索 + 分页。 */
@WebServlet("/tools")
public class ToolListServlet extends HttpServlet {

    private static final int PAGE_SIZE = 9;

    private final ToolDao toolDao = new ToolDao();
    private final CategoryDao categoryDao = new CategoryDao();
    private final FavoriteDao favoriteDao = new FavoriteDao();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        int categoryId = parseInt(request.getParameter("cat"), 0);
        String keyword = trim(request.getParameter("q"));
        int pageNo = Math.max(1, parseInt(request.getParameter("page"), 1));
        String sort = normalizeSort(request.getParameter("sort"));

        Page<Tool> page = toolDao.search(categoryId, keyword, pageNo, PAGE_SIZE, sort);
        User user = SessionUtil.currentUser(request);
        Set<Integer> favoriteIds = user == null
                ? Collections.<Integer>emptySet()
                : favoriteDao.idsByUser(user.getId());

        request.setAttribute("pageData", page);
        request.setAttribute("categories", categoryDao.findAllWithCount());
        request.setAttribute("currentCat", categoryId);
        request.setAttribute("keyword", keyword);
        request.setAttribute("sort", sort);
        request.setAttribute("favoriteIds", favoriteIds);
        request.setAttribute("totalTools", toolDao.countAll());
        // 必须在 forward 之前取：forward 之后 getRequestURI() 会变成内部 JSP 路径，
        // 导致页面上的“收藏后返回地址”指到 /WEB-INF/... 而跳 404。
        request.setAttribute("currentUrl", buildCurrentUrl(request));
        request.getRequestDispatcher("/WEB-INF/views/list.jsp").forward(request, response);
    }

    /** 排序参数白名单，非法值一律回落到「最新」 */
    static String normalizeSort(String raw) {
        if (raw != null) {
            String s = raw.trim();
            if (ToolDao.SORT_VIEW.equals(s) || ToolDao.SORT_FAVORITE.equals(s) || ToolDao.SORT_DEPLOY.equals(s)) {
                return s;
            }
        }
        return ToolDao.SORT_NEW;
    }

    static int parseInt(String text, int fallback) {        if (text == null || text.isBlank()) {
            return fallback;
        }
        try {
            return Integer.parseInt(text.trim());
        } catch (NumberFormatException e) {
            return fallback;
        }
    }

    static String trim(String text) {
        return text == null ? "" : text.trim();
    }

    /** 用原始请求拼出可回跳的站内地址（forward 前调用才准确）。 */
    static String buildCurrentUrl(HttpServletRequest request) {
        String url = request.getRequestURI();
        String query = request.getQueryString();
        return query == null || query.isEmpty() ? url : url + "?" + query;
    }
}