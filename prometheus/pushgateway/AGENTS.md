# prometheus/pushgateway

## 上游信息

| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/loongarch64-releases/pushgateway（release 版本号 = loong64 二进制同源） |
| 构建定义来源 | container-ci `prometheus/pushgateway/template/templates/`（jinja2 模板，2026-12-23 迁移基线） |
| 上游渲染方式 | jinja2（`{{ pushgateway_version }}`）+ Makefile 封装 docker build/push |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| templates/busybox-Dockerfile.template | template/Dockerfile-busybox.template | 拆分（jinja2 占位符改 `{*}`） |
| templates/distroless-Dockefile.template | template/Dockerfile-distroless.template | 拆分（同上） |
| templates/Makefile.template、apply-templates.sh | template/update.sh + template/apply-templates.sh | 重写（bash + sed） |
| — | get_versions.sh | 本地新增（loongarch64-releases/pushgateway releases） |

## 改动清单

- 同 prometheus/prometheus：builder alpine 对齐 3.24、运行基座去 registry 前缀、标签补短别名、
  update.sh 做 loong64 资产「可构建」校验
- 版本轴取 loongarch64-releases（而非上游 prometheus/pushgateway）：loong64 二进制与版本同源，
  避免「上游已发版、loong64 资产未同步」的中间态

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} / {ALPINE_VERSION} / {BUSYBOX_REF} / {DISTROLESS_REF} | update.sh | 同 prometheus/prometheus |

## 上游同步清单

1. loongarch64-releases/pushgateway 发新版后 get_versions.sh 自动报出
2. 运行基座更新时改 update.sh 中的 ref

## LoongArch64 约束

- 二进制来自 loongarch64-releases；运行基座为 LoongSon 维护镜像

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对，仅 FROM 不同）
