# library/nginx

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/nginx/pkg-oss（tag `X.Y.Z-N`，打包元数据权威来源） |
| 模板基线 | container-ci `library/nginx/resources/stable/*/Dockerfile` 稳定版生成物（2026-12-23 提取为公共模板）|
| 上游模板源头 | https://github.com/nginx/docker-nginx（模板 + update.sh 生成体系） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| stable/{alpine-slim,alpine,alpine-perl,alpine-otel,debian,debian-perl,debian-otel}/Dockerfile | template/Dockerfile-{variant}.template ×7 | **提取公共模板**（版本值→占位符；container-ci 补丁已固化在基线里） |
| entrypoint/*.sh / *.envsh | template/entrypoint/ | 1:1（仅 debian / alpine-slim 上下文携带，派生变体自基础镜像继承） |
| container-ci resources/update.sh（fork 上游 + 补丁） | template/update.sh + apply-templates.sh | 重写（版本元数据按 pkg-oss tag 动态取，不复刻上游生成器） |

## 改动清单
- 模板基线 = container-ci 稳定版生成物，故以下 container-ci 补丁**已固化**在模板内：
  ① 删除 acme 模块（ENV/包行/build target/armhf 特例）；② 删除 pkg-oss 源码包 sha512 校验；
  ③ 删除 cargo/clang-libclang 构建依赖；④ gpg1 去掉 --batch 参数；⑤ alpine-slim 的 apk 依赖解析简化；
- 变体互引改本地 tag 形态：`FROM nginx:{版本}` → `FROM library/nginx:{NGX_VER}[…]`
  （对齐 build.py 本地 tag `{org}/{name}:{tag}`；不带 registry 前缀为仓库硬规则）
- alpine 基础镜像 3.21 → `{ALPINE_VERSION}`=3.24（对齐仓库统一版本，集中管理）
- debian 基座 `{DEBIAN_VERSION}`=forky（container-ci 同款，loong64 硬约束，覆盖上游的 trixie）
- 上游模板的 `%%VAR%%` 生成器体系不复刻：7 个模板静态化（包列表/build target/packagerepo 逐变体固化），
  仅版本值走占位符；占位符命名避开 `${...}` shell 引用（{NGX_VER} ≠ ${NGINX_VERSION}）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {NGX_VER} | update.sh 入参 | Nginx 版本 |
| {PKG_REL}/{DYNPKG_REL}/{NJS_REL} | update.sh | 包修订号 N（deb 系带 ~forky 后缀，alpine 系裸 N，同上游 get_packagever） |
| {NJS_VER}/{OTEL_VER} | update.sh | njs / otel 版本（pkg-oss tag 内 contrib/src/*/version 提取） |
| {DEBIAN_VERSION}/{ALPINE_VERSION} | update.sh | 基础镜像版本（forky / 3.24） |

## 上游同步清单
1. nginx 发新版（pkg-oss 新 tag）后 get_versions.sh 自动报出（仅输出最新版）；njs/otel 随 tag 元数据自动跟随
2. 上游 docker-nginx 模板大改时重新提取 7 个模板并核对固化补丁清单是否仍需保留
3. 补 jre/新模块变体时注意构建顺序依赖（见 LoongArch64 约束）

## LoongArch64 约束
- 4 个派生变体（alpine/alpine-perl/alpine-otel/debian-perl/debian-otel）FROM 基础变体镜像，
  **构建顺序 = config.yml 变体顺序**（alpine-slim → alpine → 派生；debian → 派生）。
  `--push` 模式逐变体即推即用（经 lcr mirror 解析）；本机 `--test` 需用 docker driver
  （`docker buildx use default`）才能让派生变体看到本地基础镜像（docker-container driver 看不到）
- deb/apk 包在容器内经 pkg-oss 源码构建（loong64 不属 nginx.org 官方架构分支走源码路径）

## 已知问题
- 仅支持构建最新版（决策 D4）；版本判据为 pkg-oss tag，历史版本原理上可 build 但不承诺、CI 不回补
- debian-otel 在 container-ci 时代被停用（根因 = abseil 无 loongarch 分支）；本次补丁 ⑦ 修复，
  7 变体已全部真实构建验证通过（2026-12-23）
- 上游 nginx-otel 捆绑的 abseil 升级（含 loongarch 支持）后，补丁 ⑦ 可移除
