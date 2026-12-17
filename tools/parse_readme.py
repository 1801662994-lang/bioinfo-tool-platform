#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
把 awesome-bioinformatics 仓库的 README.md 解析成可入库的 SQL（二次开发证据脚本）。

用法：
    python tools/parse_readme.py README.md > db/imported_tools.sql

说明：
    - 原仓库 README 中的二级标题（## XXX）作为分类，列表项 [名称](链接) — 描述 作为工具
    - 生成的 SQL 先按分类名插入 bio_category（不存在才插），再按分类名关联插入 bio_tool
    - 由于原清单是英文描述，导库后可在管理后台二次编辑中文描述
"""
import re
import sys

CATEGORY_MAP = {
    "Sequence Data": "序列比对与搜索",
    "Quality Control": "转录组与表达分析",
    "Alignment": "序列比对与搜索",
    "Assembly": "基因组组装",
    "Variant Calling": "变异检测与注释",
    "Annotation": "变异检测与注释",
    "RNA-Seq": "转录组与表达分析",
    "Metagenomics": "宏基因组与微生物",
    "Phylogenetics": "系统发育与进化",
    "Visualization": "可视化与数据处理",
    "Workflow": "工作流与流程管理",
    "Protein": "蛋白质结构与药物设计",
    "Structure": "蛋白质结构与药物设计",
}

HEADING = re.compile(r"^##\s+(.+?)\s*$")
ITEM = re.compile(r"^[*\-]\s+\[(.+?)\]\((.+?)\)\s*[—-]?\s*(.*)$")


def esc(text):
    return text.replace("\\", "\\\\").replace("'", "''").strip()


def parse(path):
    rows = []
    current = "序列比对与搜索"
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            heading = HEADING.match(line)
            if heading:
                title = heading.group(1)
                current = CATEGORY_MAP.get(title, "可视化与数据处理")
                continue
            item = ITEM.match(line.rstrip())
            if item:
                name, url, desc = item.group(1), item.group(2), item.group(3)
                rows.append((current, name, url, desc))
    return rows


def to_sql(rows):
    out = ["USE bioinfo_db;", "SET NAMES utf8mb4;", ""]
    out.append("INSERT IGNORE INTO bio_category (name, description, sort) VALUES")
    cats = sorted({row[0] for row in rows})
    out.append(",\n".join("('%s', '由 README 解析导入', 99)" % esc(c) for c in cats) + ";")
    out.append("")
    out.append("INSERT INTO bio_tool (category_id, name, description, homepage)")
    out.append("SELECT c.id, v.name, v.description, v.homepage FROM (")
    values = []
    for cat, name, url, desc in rows:
        values.append("SELECT '%s' AS cat, '%s' AS name, '%s' AS description, '%s' AS homepage"
                      % (esc(cat), esc(name), esc(desc)[:900], esc(url)))
    out.append("\nUNION ALL ".join(values))
    out.append(") v JOIN bio_category c ON c.name = v.cat;")
    return "\n".join(out)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    data = parse(sys.argv[1])
    print("-- 解析到 %d 条工具记录" % len(data), file=sys.stderr)
    print(to_sql(data))