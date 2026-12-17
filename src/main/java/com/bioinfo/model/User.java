package com.bioinfo.model;

/** 平台用户，role 为 admin 时可进入管理后台。 */
public class User {

    private int id;
    private String username;
    private String passwordHash;
    private String role;
    private String createTime;

    public int getId() { return id; }
    public void setId(int id) { this.id = id; }

    public String getUsername() { return username; }
    public void setUsername(String username) { this.username = username; }

    public String getPasswordHash() { return passwordHash; }
    public void setPasswordHash(String passwordHash) { this.passwordHash = passwordHash; }

    public String getRole() { return role; }
    public void setRole(String role) { this.role = role; }

    public String getCreateTime() { return createTime; }
    public void setCreateTime(String createTime) { this.createTime = createTime; }

    public boolean isAdmin() { return "admin".equals(role); }
}