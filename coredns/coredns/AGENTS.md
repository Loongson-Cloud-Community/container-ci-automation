# coredns/coredns

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/coredns/coredns（release） |
| 模板基线 | 上游 v1.15.0 的 Dockerfile（2026-12-23 提取为公共模板） |
| loong64 二进制 | https://github.com/loongarch64-releases/coredns（coredns 单文件资产） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| 上游 Dockerfile | template/Dockerfile-debian.template | **提取公共模板**（container-ci 的 sed 补丁固化进模板，见改动清单） |
| container-ci resources/update.sh（源码解包 + sed） | template/update.sh + apply-templates.sh | 重写（只下载 loong64 二进制；上游 Dockerfile 不需要源码树，上下文最小化） |

## 改动清单
- 基础镜像: build 段 `debian:{DEBIAN_VERSION}-slim`；运行基座 `BASE` 由上游 distroless
  改 `debian:{DEBIAN_VERSION}-slim`（container-ci 起弃用 distroless，固化进模板）
- 非 root 用户: 上游 distroless 自带 65532，debian 基座没有 → 模板固化 `groupadd/useradd nonroot`（uid 65532）
- `RUN chmod +x /coredns`（loong64 预编译二进制保留可执行位）固化进模板
- 上游多阶段/`COPY --from=build` 结构保持；不再解包上游源码（Dockerfile 不引用源码）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {DEBIAN_VERSION} | update.sh | 基础镜像版本（forky） |

## 上游同步清单
1. coredns/coredns 发新版后 get_versions.sh 自动报出；loong64 二进制同步后才可构建（update.sh 判据）
2. 上游 Dockerfile 结构变化时重新提取模板并核对 3 条固化补丁是否仍需保留

## LoongArch64 约束
- 二进制来自 loongarch64-releases（上游不发布 loong64 产物）

## 已知问题
- Dockerfile 本身无版本字符串（二进制 COPY 进上下文），版本只存在于上下文与 tag（同 pyroscope）
