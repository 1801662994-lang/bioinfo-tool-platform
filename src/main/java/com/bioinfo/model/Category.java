package com.bioinfo.model;

/** 工具分类。 */
public class Category {

    private int id;
    private String name;
    private String description;
    private int sort;
    private int toolCount;

    public int getId() { return id; }
    public void setId(int id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public int getSort() { return sort; }
    public void setSort(int sort) { this.sort = sort; }

    public int getToolCount() { return toolCount; }
    public void setToolCount(int toolCount) { this.toolCount = toolCount; }
}