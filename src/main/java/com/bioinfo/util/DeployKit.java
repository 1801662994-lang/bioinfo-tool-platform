package com.bioinfo.util;

import com.bioinfo.model.Tool;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/**
 * 一键部署包生成器。
 *
 * <p>根据工具元数据推导出该工具在 bioconda 中的包名，生成一份解压即可执行的部署包：
 * install.sh（Linux/macOS）、install.ps1（Windows）、environment.yml（conda 环境）、
 * Dockerfile 与 docker-compose.yml（容器方式）、README.md（使用说明）。</p>
 *
 * <p>只做包内文件生成，不发起任何网络请求，也不在服务器上执行安装。</p>
 */
public final class DeployKit {

    /** 工具名转成 slug 后与 bioconda 实际包名不一致的条目 */
    private static final Map<String, String> ALIAS = new LinkedHashMap<>();

    static {
        ALIAS.put("bowtie-2", "bowtie2");
        ALIAS.put("bowtie-1", "bowtie");
        ALIAS.put("hisat-2", "hisat2");
        ALIAS.put("ncbi-blast", "blast");
        ALIAS.put("blast-plus", "blast");
        ALIAS.put("gatk", "gatk4");
        ALIAS.put("iq-tree", "iqtree");
        ALIAS.put("iq-tree-2", "iqtree");
        ALIAS.put("raxml-ng", "raxml-ng");
        ALIAS.put("fast-qc", "fastqc");
        ALIAS.put("multi-qc", "multiqc");
        ALIAS.put("vcftools", "vcftools");
        ALIAS.put("plink-1-9", "plink");
        ALIAS.put("plink-2", "plink2");
        ALIAS.put("bed-tools", "bedtools");
        ALIAS.put("samtools", "samtools");
        ALIAS.put("bcftools", "bcftools");
        ALIAS.put("nextflow", "nextflow");
        ALIAS.put("snakemake", "snakemake");
    }

    private DeployKit() {
    }

    /** 工具名 → 安装标识（同时用作 conda 环境名、镜像名、目录名） */
    public static String packageName(Tool tool) {
        String raw = tool.getName() == null ? "" : tool.getName().trim().toLowerCase(Locale.ROOT);
        String slug = raw.replaceAll("[^a-z0-9]+", "-").replaceAll("^-+", "").replaceAll("-+$", "");
        if (slug.isEmpty()) {
            slug = "tool" + tool.getId();
        }
        String alias = ALIAS.get(slug);
        return alias == null ? slug : alias;
    }

    /** 在详情页直接展示、可复制执行的 conda 命令 */
    public static String condaCommand(Tool tool) {
        String pkg = packageName(tool);
        return "conda create -y -n " + pkg + " -c bioconda -c conda-forge " + pkg
                + "\nconda activate " + pkg
                + "\n" + pkg + " --version";
    }

    /** 详情页展示的 Docker 命令 */
    public static String dockerCommand(Tool tool) {
        String pkg = packageName(tool);
        return "docker build -t biotools/" + pkg + ":latest ."
                + "\ndocker run --rm -it -v \"$PWD/data:/work\" biotools/" + pkg + ":latest";
    }

    /** 详情页展示的源码编译命令 */
    public static String sourceCommand(Tool tool) {
        String pkg = packageName(tool);
        String repo = blank(tool.getHomepage()) ? "<项目仓库地址>" : tool.getHomepage();
        return "git clone " + repo + "\ncd " + pkg + "\n# 按仓库 README 的编译说明执行";
    }

    /** 打包成 zip（UTF-8 文件名，外层带一个目录避免解压散落） */
    public static byte[] buildZip(Tool tool) throws IOException {
        String base = packageName(tool) + "-deploy/";
        ByteArrayOutputStream bos = new ByteArrayOutputStream();
        try (ZipOutputStream zos = new ZipOutputStream(bos, StandardCharsets.UTF_8)) {
            put(zos, base + "README.md", readme(tool));
            put(zos, base + "install.sh", installSh(tool));
            put(zos, base + "install.ps1", installPs1(tool));
            put(zos, base + "environment.yml", environmentYml(tool));
            put(zos, base + "Dockerfile", dockerfile(tool));
            put(zos, base + "docker-compose.yml", composeYml(tool));
            put(zos, base + "data/.gitkeep", "");
        }
        return bos.toByteArray();
    }

    // ------------------------------------------------------------------
    // 包内文件
    // ------------------------------------------------------------------

    private static String readme(Tool tool) {
        String pkg = packageName(tool);
        String now = new SimpleDateFormat("yyyy-MM-dd HH:mm").format(new Date());
        String desc = blank(tool.getDescription()) ? "（平台未提供简介）" : tool.getDescription();
        String repo = blank(tool.getHomepage()) ? "未提供" : tool.getHomepage();
        StringBuilder sb = new StringBuilder();
        sb.append("# ").append(tool.getName()).append(" 本地一键部署包\n\n");
        sb.append("> 由 BioTools 生物信息学工具资源管理平台生成于 ").append(now).append("\n\n");
        sb.append("| 项 | 值 |\n| --- | --- |\n");
        sb.append("| 工具 | ").append(tool.getName()).append(" |\n");
        sb.append("| 分类 | ").append(blank(tool.getCategoryName()) ? "未分类" : tool.getCategoryName()).append(" |\n");
        sb.append("| 开发语言 | ").append(blank(tool.getLanguage()) ? "未标注" : tool.getLanguage()).append(" |\n");
        sb.append("| 开源协议 | ").append(blank(tool.getLicense()) ? "未标注" : tool.getLicense()).append(" |\n");
        sb.append("| 项目地址 | ").append(repo).append(" |\n");
        sb.append("| 安装标识 | `").append(pkg).append("` |\n\n");
        sb.append("简介：").append(desc).append("\n\n");

        sb.append("## 方式一：Conda（推荐，Linux / macOS / WSL）\n\n");
        sb.append("```bash\nchmod +x install.sh\n./install.sh\n");
        sb.append("conda activate ").append(pkg).append("\n").append(pkg).append(" --version\n```\n\n");
        sb.append("Windows 用 PowerShell：\n\n");
        sb.append("```powershell\n.\\install.ps1\nconda activate ").append(pkg).append("\n```\n\n");
        sb.append("如果本机还没装 conda，先装 Miniconda：<https://docs.conda.io/en/latest/miniconda.html>\n\n");

        sb.append("## 方式二：Docker（不污染本机环境）\n\n");
        sb.append("```bash\ndocker build -t biotools/").append(pkg).append(":latest .\n");
        sb.append("docker run --rm -it -v \"$PWD/data:/work\" biotools/").append(pkg).append(":latest\n```\n\n");
        sb.append("`data/` 会挂载到容器内 `/work`，把待处理文件放进去即可。\n\n");

        sb.append("## 方式三：源码编译\n\n");
        sb.append("```bash\ngit clone ").append(repo).append("\n");
        sb.append("cd ").append(pkg).append("\n# 按仓库 README 的说明编译安装\n```\n\n");

        sb.append("## 验证\n\n```bash\n").append(pkg).append(" --version\n").append(pkg).append(" --help\n```\n\n");
        sb.append("## 卸载\n\n");
        sb.append("- Conda：`conda env remove -n ").append(pkg).append("`\n");
        sb.append("- Docker：`docker rmi biotools/").append(pkg).append(":latest`\n\n");
        sb.append("---\n\n");
        sb.append("本部署包由课程项目 BioTools 自动生成，工具版权与许可归其原作者，请遵守 ")
          .append(blank(tool.getLicense()) ? "项目声明的开源协议" : tool.getLicense()).append("。\n");
        return sb.toString();
    }

    private static String installSh(Tool tool) {
        String pkg = packageName(tool);
        return "#!/usr/bin/env bash\n"
                + "# " + tool.getName() + " 一键部署（Conda 方式）\n"
                + "# 用法：chmod +x install.sh && ./install.sh\n"
                + "set -euo pipefail\n"
                + "\n"
                + "ENV_NAME=\"" + pkg + "\"\n"
                + "\n"
                + "if ! command -v conda >/dev/null 2>&1; then\n"
                + "  echo \"[错误] 未检测到 conda。请先安装 Miniconda：https://docs.conda.io/en/latest/miniconda.html\" >&2\n"
                + "  exit 1\n"
                + "fi\n"
                + "\n"
                + "echo \"[1/2] 创建并安装环境 ${ENV_NAME}（首次约需几分钟）...\"\n"
                + "conda env create -f environment.yml || conda env update -f environment.yml --prune\n"
                + "\n"
                + "echo \"[2/2] 完成\"\n"
                + "echo \"激活方式：conda activate ${ENV_NAME}\"\n"
                + "echo \"验证命令：${ENV_NAME} --version\"\n";
    }

    private static String installPs1(Tool tool) {
        String pkg = packageName(tool);
        return "# " + tool.getName() + " 一键部署（Conda 方式，Windows PowerShell）\n"
                + "# 用法：右键“使用 PowerShell 运行”，或在此目录执行 .\\install.ps1\n"
                + "$ErrorActionPreference = \"Stop\"\n"
                + "\n"
                + "$envName = \"" + pkg + "\"\n"
                + "\n"
                + "if (-not (Get-Command conda -ErrorAction SilentlyContinue)) {\n"
                + "    Write-Host \"[错误] 未检测到 conda，请先安装 Miniconda for Windows：https://docs.conda.io/en/latest/miniconda.html\" -ForegroundColor Red\n"
                + "    exit 1\n"
                + "}\n"
                + "\n"
                + "Write-Host \"[1/2] 创建并安装环境 $envName（首次约需几分钟）...\" -ForegroundColor Cyan\n"
                + "conda env create -f (Join-Path $PSScriptRoot \"environment.yml\")\n"
                + "if ($LASTEXITCODE -ne 0) {\n"
                + "    conda env update -f (Join-Path $PSScriptRoot \"environment.yml\") --prune\n"
                + "}\n"
                + "\n"
                + "Write-Host \"[2/2] 完成\" -ForegroundColor Green\n"
                + "Write-Host \"激活方式：conda activate $envName\"\n"
                + "Write-Host \"验证命令：$envName --version\"\n";
    }

    private static String environmentYml(Tool tool) {
        String pkg = packageName(tool);
        return "# " + tool.getName() + " 运行环境\n"
                + "name: " + pkg + "\n"
                + "channels:\n"
                + "  - bioconda\n"
                + "  - conda-forge\n"
                + "  - defaults\n"
                + "dependencies:\n"
                + "  - " + pkg + "\n";
    }

    private static String dockerfile(Tool tool) {
        String pkg = packageName(tool);
        String desc = blank(tool.getDescription()) ? tool.getName() : tool.getDescription().replace("\"", "'");
        if (desc.length() > 160) {
            desc = desc.substring(0, 160);
        }
        return "# " + tool.getName() + " 容器镜像\n"
                + "FROM continuumio/miniconda3:latest\n"
                + "\n"
                + "LABEL org.opencontainers.image.title=\"" + pkg + "\" \\\n"
                + "      org.opencontainers.image.description=\"" + desc + "\" \\\n"
                + "      org.opencontainers.image.source=\"" + (blank(tool.getHomepage()) ? "" : tool.getHomepage()) + "\"\n"
                + "\n"
                + "RUN conda install -y -n base -c bioconda -c conda-forge " + pkg + " \\\n"
                + "    && conda clean -afy\n"
                + "\n"
                + "WORKDIR /work\n"
                + "CMD [\"/bin/bash\"]\n";
    }

    private static String composeYml(Tool tool) {
        String pkg = packageName(tool);
        return "# " + tool.getName() + " 容器编排\n"
                + "# 用法：docker compose up -d --build\n"
                + "services:\n"
                + "  " + pkg + ":\n"
                + "    build: .\n"
                + "    image: biotools/" + pkg + ":latest\n"
                + "    working_dir: /work\n"
                + "    volumes:\n"
                + "      - ./data:/work\n"
                + "    tty: true\n"
                + "    stdin_open: true\n";
    }

    // ------------------------------------------------------------------
    // 工具方法
    // ------------------------------------------------------------------

    private static void put(ZipOutputStream zos, String name, String content) throws IOException {
        ZipEntry entry = new ZipEntry(name);
        zos.putNextEntry(entry);
        zos.write(content.getBytes(StandardCharsets.UTF_8));
        zos.closeEntry();
    }

    private static boolean blank(String s) {
        return s == null || s.trim().isEmpty();
    }
}
