# library/api-firewall

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/wallarm/api-firewall（git tag `vX.Y.Z`） |
| 模板基线 | 上游根目录成品 Dockerfile（erlang 直下模式） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| 上游 Dockerfile + 源码树 | dockerfiles/{version}/debian/ | update.sh 克隆 + 基础镜像/构建参数适配（1:1 + 4 处 sed） |

## 改动清单
- builder 基座 `golang:{线}-alpine*` → `golang:{完整版本}-alpine`：按上游声明的版本线
  在**本仓库 library/golang 的已构建版本**（processed_versions.txt）中解析最新同线版本
  （交叉引用，保证 tag 在 lcr 存在；无同线版本时回退到数值最近的已构建线并打 WARN，
  如 v0.7.4 声明 1.21 → 回退 1.23.12，Go 工具链向后兼容可构建 go 1.21 源码）
- 运行基座 alpine 统一 3.24（通用 sed，覆盖上游任意 pin）
- 构建参数 `APIFIREWALL_VERSION`/`APIFIREWALL_NAMESPACE` 由构建期 build-arg 改为 update.sh 注入
- container-ci 的 minor 线版本轴（versions.json 映射）改为完整版本轴，历史版本由 get_versions 窗口报出

## 变量表
无占位符（erlang 直下模式；值由 update.sh sed 注入）

## 上游同步清单
1. wallarm/api-firewall 发新 tag 后自动报出（窗口=最近 3 条版本线）
2. library/golang 清理历史版本后若缺 builder 基座同线版本，update.sh 回退最近可用线并打 WARN（回补同线版本可消除告警）
## LoongArch64 约束
- Go 源码构建；builder 基座必须是 lcr 已有 loong64 golang 镜像
## 已知问题
- 无未解决问题
