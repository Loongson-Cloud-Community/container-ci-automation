# langgenius/dify-sandbox

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/langgenius/dify-sandbox（release；conf/dependencies/docker 文件按 tag 取） |
| 构建定义来源 | container-ci `langgenius/dify-sandbox/resources/Dockerfile.template`（>0.2.12 的构建定义，2026-12-23 迁移基线） |
| loong64 入口 | https://github.com/loongarch64-releases/dify-sandbox（env / main 单文件资产） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-default.template | 1:1（无版本占位符；ARG 默认值保持上游） |
| resources/update.sh + prepare()（上下文组装） | template/update.sh | 重写（直下模式：raw 文件 + loong64 入口） |

## 改动清单
- 版本范围: 只迁移 >0.2.12 的构建定义（container-ci 对 <=0.2.12 走「下载上游 dockerfile + sed」
  的历史分支，已过时不再迁移）
- FROM `python:3.10-sid` 为上游 ARG 默认值原样保留（见已知问题）；标签补 `{minor_version}`/`{major_version}` 短别名
## 上游同步清单
1. langgenius/dify-sandbox 发新版后 get_versions.sh 自动报出；上游 conf/dependencies/docker 布局变化时 update.sh 显式失败
## LoongArch64 约束
- 运行入口（env/main）来自 loongarch64-releases；node 工具链走 loong64/node 镜像源
## 已知问题
- `python:3.10-sid` 基础镜像 tag 的来源待确认（docker.io 历史 tag / lcr 遗留）；
  本地 library/php 系项目与此无依赖关系，若解析失败需改 ARG PYTHON_VERSION
