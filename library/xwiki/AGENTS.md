# library/xwiki

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/xwiki/xwiki-platform（git tag `xwiki-platform-X.Y.Z`） |
| 模板基线 | xwiki/xwiki-docker 18/{mariadb,mysql,postgres}-tomcat/Dockerfile（2026-12-23 提取为公共模板） |
| 运行基座 | 本地 library/tomcat（变体 tag 见改动清单） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| {major}/{db}-tomcat/Dockerfile ×3 | template/Dockerfile-{mariadb,mysql,postgres}.template | **提取公共模板**（JDBC 段按库不同 → 每变体一模板） |
| {major}/{db}-tomcat/ 辅助文件（setenv.sh、hibernate.cfg.xml、logback-*.xml、docker-entrypoint.sh） | dockerfiles/{version}/{db}/ | update.sh 按大版本目录拷贝（1:1） |

## 改动清单
- 运行基座: 上游 `FROM tomcat:{major}-jre{N}` → 本地 `tomcat:{line}-jdk{N}`（如 `tomcat:10.1-jdk25`）——
  **本地 library/tomcat 无 jre* 变体**（temurin 仅 JDK，见其 AGENTS.md），以 jdk* 承接；
  大版本 → tomcat 线映射（9→9.0 / 10→10.1 / 11→11.0）由 update.sh 解析上游 FROM 推导
- LibreOffice: 官方 deb 无 loong64 → 删除其下载段，改发行版包 `libreoffice fontconfig fonts-dejavu`（固化进模板）
- **恢复 XWiki war 校验**（container-ci 删除校验）：`{SHA256}` 由 update.sh 本地下载计算
- 标签: 每口味 `{version}-{db}` 族，无裸标签（三口味无默认，避免互相覆盖）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} / {SHA256} | update.sh | XWiki 版本 / war sha256 |
| {TOMCAT_TAG} | update.sh | 本地 tomcat 变体 tag（上游 FROM 解析 + 线映射） |

## 上游同步清单
1. xwiki-platform 发新 tag 后 get_versions.sh 自动报出（仅限 xwiki-docker 有构建目录的大版本）
2. xwiki-docker 新增大版本目录（如 19/）自动纳入；JDBC 段变化时重新提取三个模板
3. 本地 library/tomcat 补 jre 变体后可把映射改回 jre（见改动清单）

## LoongArch64 约束
- LibreOffice 用发行版包（官方 deb 无 loong64）；运行基座 tomcat/jdk 为 LoongArch 源码构建链

## 已知问题
- 运行基座以 jdk* 承接上游 jre*（镜像体积略大），待 temurin jre 线扩展后回切
