# langgenius/dify-plugin-daemon

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/langgenius/dify-plugin-daemon（release + 源码 tag tarball） |
| 模板基线 | 上游 v0.6.20 的 docker/local.dockerfile、docker/serverless.dockerfile（2026-12-23 提取为公共模板） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| docker/local.dockerfile | template/Dockerfile-local.template | **提取公共模板**（container-ci 补丁集固化，见改动清单） |
| docker/serverless.dockerfile | template/Dockerfile-serverless.template | 提取公共模板（golang-alpine / alpine 基座） |
| 源码 tag tarball | dockerfiles/{version}/{variant}/ | update.sh 解包（Go 构建上下文） |
| uv.toml（pypi 镜像配置） | 同上下文 | update.sh 生成（container-ci 同款内容） |

## 改动清单
- container-ci 补丁集固化进模板: ① builder `golang:{GOLANG_VERSION}`（版本线从上游 FROM 解析）；
  ② 运行基座 ubuntu:24.04 → `debian:{DEBIAN_VERSION}`（serverless 为 `alpine:{ALPINE_VERSION}`）；
  ③ python3.12 发行版包不可用（Debian forky 无 3.12）→ **源码构建 Python 3.12.10** 并 update-alternatives；
  ④ uv 走 loongnix pypi 源 + 固定 0.9.9；⑤ dify_plugin 安装同源；⑥ 增补 python 构建依赖包列表；
  ⑦ uv.toml COPY 进 /etc/uv/
- 变体: local / serverless 各自独立标签族（container-ci 两构建同 tag 互相覆盖，本地拆开）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} | update.sh | 版本号（Go ldflags 注入） |
| {GOLANG_VERSION} | update.sh | Go 版本线（上游 local.dockerfile FROM 解析） |
| {DEBIAN_VERSION} / {ALPINE_VERSION} | update.sh | 运行基座版本 |
| {UV_VERSION} | update.sh | uv 版本（container-ci 固定 0.9.9） |

## 上游同步清单
1. langgenius/dify-plugin-daemon 发新版后自动报出；Go 版本线随上游 FROM 自动跟随
2. 上游 dockerfile 结构变化时重新提取模板并核对 7 条固化补丁是否仍需保留

## LoongArch64 约束
- Go 构建在 loong64 原生进行；Python 3.12 本地源码构建（Debian forky 无 3.12 包）；
  pypi 走 lpypi.loongnix.cn 镜像（外网 pypi 不可用时的既有解法）

## 已知问题
- Python 3.12.10 源码构建耗时较长（多阶段构建的 runtime 段）；uv 版本 0.9.9 为 container-ci 时代固定值，
  与 loongnix pypi 源的 uv 发布节奏绑定，升级需同步验证镜像源
