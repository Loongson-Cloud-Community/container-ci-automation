# kong/kong

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/Kong/kong（release） |
| 构建定义来源 | container-ci `kong/kong/resources/Dockerfile.template`（2026-12-23 迁移基线） |
| entrypoint | https://github.com/Kong/docker-kong（按 tag 取 docker-entrypoint.sh） |
| loong64 二进制 | https://github.com/loongarch64-releases/kong（kong_{v}_loongarch64.deb） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-debian.template | 拆分（`__KONG_VERSION__`→`{VERSION}`） |
| dockerfile-maker.sh + prepare() | template/update.sh | 重写（直下模式：下载 entrypoint + 渲染） |

## 改动清单
- 基础镜像: `debian:forky-slim`（上游模板已是 forky，仅去 registry 前缀（约束 2），值集中 update.sh）
- 标签补 `{minor_version}`/`{major_version}` 短别名；「可构建」判据 = loong64 deb 资产存在
## 上游同步清单
1. Kong/kong 发新版后自动报出；entrypoint 跟随 docker-kong 同名 tag
## LoongArch64 约束
- 二进制来自 loongarch64-releases 的 loong64 deb 包
## 已知问题
- 无未解决问题
