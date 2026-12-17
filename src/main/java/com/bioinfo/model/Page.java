package com.bioinfo.model;

import java.util.Collections;
import java.util.List;

/** 简单分页对象。 */
public class Page<T> {

    private final List<T> list;
    private final int pageNo;
    private final int pageSize;
    private final long total;

    public Page(List<T> list, int pageNo, int pageSize, long total) {
        this.list = list;
        this.pageNo = pageNo;
        this.pageSize = pageSize;
        this.total = total;
    }

    public List<T> getList() { return list == null ? Collections.<T>emptyList() : list; }
    public int getPageNo() { return pageNo; }
    public int getPageSize() { return pageSize; }
    public long getTotal() { return total; }

    public int getTotalPages() {
        return total == 0 ? 1 : (int) ((total + pageSize - 1) / pageSize);
    }

    public boolean isHasPrev() { return pageNo > 1; }
    public boolean isHasNext() { return pageNo < getTotalPages(); }
    public int getPrevPage() { return Math.max(1, pageNo - 1); }
    public int getNextPage() { return Math.min(getTotalPages(), pageNo + 1); }
    public long getStartRow() { return total == 0 ? 0 : (long) (pageNo - 1) * pageSize + 1; }
    public long getEndRow() { return Math.min(total, (long) pageNo * pageSize); }
}