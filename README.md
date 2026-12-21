<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->
# ZTE F7615UV3b（ZX279133 + MT7916）补丁 / 自建组件合集

> 固件本体见：<https://github.com/pwrt2010g/ZTE-F7615uv3b--Wrt>（Releases：`v30`（含 v29 + v30 资产）、`v31`、`v32`、`v33`，每个 Release 附 `sha256sums.txt`）
> 本仓库是固件之外的配套资源，只针对 **F7615UV3b**，与 `xg2010g` / `xg2010g-extras` 互不影响。

## 目录

| 目录 | 内容 | 文件数 |
|---|---|---:|
| `01-补丁/` | MT7916 mtwifi 驱动补丁 6 件（含 ZWRT 上游自带 2 件）、ZX279133 PCIe 内核补丁、F7615UV3b 的 DTS、以及本地整包改动 diff | 11 |
| `02-自建组件/` | `root/` 为 overlay 结构（对应路由器 `/`）：Mesh 组网页面（前端 + menu + acl + CGI + mesh-ctl）、LED 面板页面与扫描脚本、rpcd 自愈、首次开机 uci-defaults、rc.d 启动链接 | 18 |
| `03-构建集成/` | 需要放回 ZWRT 源码树 `package/zte/` 的文件：`zte-mtwifi-dat`（含 WNM/WDS/信道逻辑）、功率上报、caldata 脚本、默认 LAN IP、mtwifi 前端 | 9 |
| `04-版本记录/` | v1 – v33 迭代记录（每版解决了什么） | 1 |

## 基线

- 源码：`fxfall/ZWRT`，合并上游 `ad4ee5a`（Linux 7.3.8）后的本地树
- 固件：v33（HE160 → 36-64 / 160MHz；HE80 → 149-165 / 80MHz；2.4G 自动信道保 40MHz）
- 补丁编号与 ZWRT 现有 0xx 系列不冲突：本地新增为 `104-mgmt-txpwr-decl`（原 100- 与上游 `100-zte-woe-0cpu-offload` 重号，2026-12-21 改名）、`102`、`103`

## 使用

- **补丁**：先读 `01-补丁/00-README-补丁说明.md`，里面注明每件补丁的来源（本地新增 / ZWRT 上游自带）和作用。mtwifi 补丁放回 `package/zte/zte-mt7916-mtwifi/patches/`，内核补丁替换 `target/linux/zte/patches-7.3/242-pci-zx279133-pcie.patch`，DTS 覆盖 `target/linux/zte/files/arch/arm64/boot/dts/zte/zx279133-zte-f7615uv3b.dts`。
- **自建组件**：`02-自建组件/root/` 整个覆盖到固件根目录（或对应 `target/linux/zte/base-files/`）。脚本 755、配置/页面 644，见 `02-自建组件/README.md`。
- **构建集成**：`03-构建集成/package/` 按目录名放回 `package/zte/`，其中 `zte-mtwifi-dat`、`zte-mtwifi-txpower-boost` 必须保持 755。

## 说明

- 不含固件镜像、不含任何密码 / 密钥 / 宽带账号。
- `01-补丁/04-本地整包改动/` 是相对 ZWRT 上游基线的完整 diff（含 DTS 与内核补丁），仅作对照，不建议直接 `git apply` 到新版本。
- 补丁与脚本按原样提供，刷机 / 改系统有风险，后果自负。
