# langgenius/dify

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/langgenius/dify（git tag X.Y.Z） |
| 模板基线 | web=上游 web/Dockerfile + 补丁；api=container-ci api-dockerfile.template |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| 上游源码树（tag tarball） | dockerfiles/{version}/{web,api}/ | update.sh 解包（构建上下文=完整源码树） |
| container-ci resources/dockerfile-maker.sh | template/dockerfile-maker.sh | **原样固化**（bash，Dockerfile 补丁集） |
| container-ci patch.sh | template/patch.sh | **原样固化** + 3 处修复（见改动清单） |
| container-ci resources/api-dockerfile.template | template/api-dockerfile.template | 保留（python 基座参数化） |

## 改动清单
- 双镜像收敛：container-ci 的 `library/dify-web` / `library/dify-api` 两镜像名 →
  单项目 `{version}-web` / `{version}-api` 标签族（同 langgenius/dify-plugin-daemon 先例）
- patch.sh 修复（历史失败根因）：
  ① `/dependencies = \[/` 锚定为 `^`（误中 `exclude-dependencies` 等键导致 TOML 破损，uv lock 解析失败）；
  ② unstructured 强插行（`~=0.21.5`）改为「仅当存在直接依赖时做 epub extra 手术、保留上游版本约束」
  （强插约束与 1.21 新依赖 graphon 冲突导致 uv lock 无解）；
  ③ `uv python install/lock --python 3.12` 参数化 `{PYTHON_MINOR}`（dify 1.21 起要求 3.13）
- api 模板 `FROM python:3.12` → `python:{PYTHON_MINOR}`（update.sh 从上游 api/pyproject.toml
  的 requires-python 解析）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {PYTHON_MINOR} | update.sh | Python 版本线（上游 requires-python 解析） |

## 上游同步清单
1. langgenius/dify 发新 tag 后自动报出（窗口=最近 3 条版本线）
2. 上游 web/Dockerfile 构建结构大改时 dockerfile-maker.sh 补丁需重新甄别（docs/02 方法论）
## LoongArch64 约束
- web 构建依赖 loongarch64-releases 的 swc/lightningcss/tailwind/next 预编译 .so（patch.sh 下载注入）
- api 依赖走 lpypi/loong64 源（onnxruntime wheel 走 loong64/uv 等）
## 已知问题
- patch.sh 引擎为 container-ci 时代补丁集固化，对上游新版本线的覆盖性靠 version 条件分支维持，
  上游依赖图大改时需逐条甄别（docs/02「sed 补丁集固化前逐条甄别」条目）
- uv 0.8.9 对新版 pyproject 的 `exclude-dependencies` 字段仅告警不致命；uv 升级后复核
