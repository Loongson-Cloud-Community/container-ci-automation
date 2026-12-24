# library/znc

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/znc/znc（git tag `znc-X.Y.Z`） |
| 模板基线 | 上游 docker/slim、docker/full 成品 Dockerfile（erlang 直下模式） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| docker/slim/、docker/full/（含子模块源码上下文） | dockerfiles/{version}/{slim,full}/ | update.sh 克隆 + 基础镜像适配（1:1 + 2 处 sed） |

## 改动清单
- slim: `FROM alpine:{版本}` → `alpine:3.24`（仓库统一版本）
- full: `FROM znc:slim` → `library/znc:{VERSION}-slim`（变体互引，构建顺序=config.yml 变体顺序，同 library/nginx）
- 标签收敛：slim `{version}-slim` 族；full 裸标签族 + latest（container-ci 同款语义）

## 变量表
无占位符（erlang 直下模式；版本值随上游 tag 原样）

## 上游同步清单
1. znc/znc 发新 tag 后自动报出；上游 docker/ 目录结构变化时 update.sh 判据报错
## LoongArch64 约束
- 源码构建（含 contrib 子模块），alpine 工具链
## 已知问题
- 无未解决问题
