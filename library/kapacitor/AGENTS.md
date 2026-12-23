# library/kapacitor

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/influxdata/kapacitor（release） |
| 构建定义来源 | container-ci `library/kapacitor/resources/`（Dockerfile.template + dockerfile-maker.sh，2026-12-23 迁移基线） |
| 辅助文件 | https://github.com/influxdata/influxdata-docker（kapacitor/{X.Y}/alpine/ 按版本线取） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-alpine.template | 拆分（`__APACITOR_VER__`→`{VERSION}`） |
| dockerfile-maker.sh（版本条件补丁） | template/apply-templates.sh | 重写（保留 >=1.7 / >=1.8 条件 sed，见改动清单） |
| influxdata-docker kapacitor/{X.Y}/alpine/* | dockerfiles/…/alpine/ | update.sh 按版本线拷贝（1:1） |

## 改动清单
- 基础镜像: `alpine:latest` → `alpine:3.24`（对齐仓库统一版本，集中管理）；去 registry 前缀（约束 2）
- **保留版本条件补丁**（忠实迁移）：>=1.7 补 kapacitor 用户/目录创建；>=1.8 `su-exec→setpriv`
  （新版本恒 >=1.8，条件保留仅为可重渲染历史版本）
- 标签补 `{minor_version}`/`{major_version}` 短别名
## 上游同步清单
1. influxdata/kapacitor 发新版后自动报出；influxdata-docker 无对应版本线目录时 update.sh 显式失败
## LoongArch64 约束
- 二进制来自 loongarch64-releases 的 loong64 发行包
## 已知问题
- 无未解决问题（渲染与 container-ci 旧流水线 dockerfile-maker 逻辑等价）
