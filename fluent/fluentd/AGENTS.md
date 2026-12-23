# fluent/fluentd

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/fluent/fluentd（release） |
| 模板基线 | fluent/fluentd-docker-image v1.20/debian 的 Dockerfile（2026-12-23 提取为公共模板） |
| 辅助文件 | fluentd-docker-image v{X.Y}/debian/（entrypoint.sh、fluent.conf） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| 上游 debian/Dockerfile | template/Dockerfile-debian.template | **提取公共模板**（gem 段收敛 `{BLOCK_GEMS}`，Ruby 线 `{RUBY_VERSION}`） |
| gem 安装段 | versions.json 的 block_gems | update.sh 从上游对应版本线提取（跟随后续 gem 升版） |
| entrypoint.sh / fluent.conf | dockerfiles/…/debian/ | update.sh 从上游版本线目录拷贝（1:1） |

## 改动清单
- 基础镜像: `ruby:{RUBY_VERSION}-slim`（Ruby 版本线由 update.sh 从上游 FROM 解析，跟随后续升线）
- container-ci 补丁固化: buildDeps 增加 `libssl-dev pkg-config`（loong64 gem 原生扩展需要）
- 旧补丁不迁移: tini 插入（<=1.16 历史分支）、jemalloc GCC16 补丁（上游 jemalloc 5.4.0 已修复）
- `{BLOCK_GEMS}` 用 awk 整段注入（多行文本，sed 无法处理）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} | update.sh | Fluentd 版本 |
| {RUBY_VERSION} | update.sh | Ruby 版本线（上游 FROM 解析） |
| {BLOCK_GEMS} | update.sh | gem 安装段（上游提取） |

## 上游同步清单
1. fluent/fluentd 发新版后自动报出；fluentd-docker-image 新版本线目录（v{X.Y}）自动跟随
2. 上游 gem 段格式变化时 update.sh 提取报错
## LoongArch64 约束
- jemalloc `--with-lg-page=16`（上游多架构模板自带 loong64 路径）
## 已知问题
- 无未解决问题
