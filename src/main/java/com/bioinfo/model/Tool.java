package com.bioinfo.model;

/** 生物信息工具资源。 */
public class Tool {

    private int id;
    private int categoryId;
    private String categoryName;
    private String name;
    private String description;
    private String homepage;
    private String language;
    private String license;
    private int viewCount;
    private int deployCount;
    private int favoriteCount;
    private String createTime;

    public int getId() { return id; }
    public void setId(int id) { this.id = id; }

    public int getCategoryId() { return categoryId; }
    public void setCategoryId(int categoryId) { this.categoryId = categoryId; }

    public String getCategoryName() { return categoryName; }
    public void setCategoryName(String categoryName) { this.categoryName = categoryName; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public String getHomepage() { return homepage; }
    public void setHomepage(String homepage) { this.homepage = homepage; }

    public String getLanguage() { return language; }
    public void setLanguage(String language) { this.language = language; }

    public String getLicense() { return license; }
    public void setLicense(String license) { this.license = license; }

    public int getViewCount() { return viewCount; }
    public void setViewCount(int viewCount) { this.viewCount = viewCount; }

    /** 部署包下载次数 */
    public int getDeployCount() { return deployCount; }
    public void setDeployCount(int deployCount) { this.deployCount = deployCount; }

    /** 被收藏次数（由 user_favorite 聚合得到，不落冗余列） */
    public int getFavoriteCount() { return favoriteCount; }
    public void setFavoriteCount(int favoriteCount) { this.favoriteCount = favoriteCount; }

    public String getCreateTime() { return createTime; }
    public void setCreateTime(String createTime) { this.createTime = createTime; }
}