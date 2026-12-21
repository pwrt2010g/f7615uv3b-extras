<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->
# 补丁说明（F7615UV3b / MT7916 + ZX279133）

基线：ZWRT（ImmortalWrt 25.12，Linux 7.3.8，MT7916 mtwifi 7.6.7.3 私有驱动）

## 01-mtwifi驱动/ → `package/zte/zte-mt7916-mtwifi/patches/`

| 补丁 | 来源 | 作用 |
|---|---|---|
| `099-zte-linux-7.3-mt7916-compat.patch` | 上游自带，本地微调 | 让 mtwifi 7.6.7.3 在 Linux 7.3 上编译通过：`ccflags-y` 带入 EXTRA_CFLAGS，补 `netif_rx_ni`、`from_timer`、`strncpy` 等新旧内核差异 |
| `104-mgmt-txpwr-decl.patch`（2026-12-21 由 `100-` 改名，避免与上游 `100-zte-woe-0cpu-offload` 重号） | 本地新增 | 在 `ap_cfg.c`、`cmm_cfg.c` 中前置声明 `wtbl_update_pwr_offset()`，修复 `MGMT_TXPWR_CTRL` 打开后的隐式声明编译错误 |
| `100-zte-woe-0cpu-offload.patch` | ZWRT 上游自带 | WOE（Wi-Fi 卸载引擎）绑 CPU0，配合 ZX279133 NPU 做无线硬件转发 |
| `101-zte-fix-dbdc-wds-and-mbss-wext.patch` | ZWRT 上游自带 | DBDC 下 WDS 与 MBSS 的 wext 接口修复 |
| `102-zte-wnm-enable-dbdc.patch` | 本地新增 | 在 `multi_profile.c` 增加 `WNMEnable` 合并规则。DBDC 双频合并 profile 时原来只保留第一个频段的值，导致 5G 的 802.11v（BTM）失效 |
| `103-zte-2g-auto-channel-fallback.patch` | 本地新增（v31） | 修 `be_phy.c` 的 `phy_freq_adjust()`：40MHz 中心信道计算失败时先尝试反向扩展方向，仍失败才降 20MHz，不再直接 `return FALSE` 放弃整个射频配置（原症状：2.4G 自动选信道后无信标） |

## 02-内核/ → `target/linux/zte/patches-7.3/`

| 补丁 | 来源 | 作用 |
|---|---|---|
| `242-pci-zx279133-pcie.patch` | 上游自带，本地重写 | ZX279133 PCIe 控制器复位时序：MT7916 端点需要约 6 秒复位低电平 + 同时拉低 PERST/GPIO，才能退出 Polling.Compliance 完成 L0 训练。解决冷启动 Wi-Fi 不枚举 |

## 03-DTS/

| 文件 | 作用 |
|---|---|
| `zx279133-zte-f7615uv3b.dts` | F7615UV3b 设备树：MT7916 的 PCIe 复位脚与 pinmux、2.5G PHY（ZX279051）复位脚 gpio1.0、面板 LED 定义、USB/PCIe 节点等 |

## 04-本地整包改动/

| 文件 | 内容 |
|---|---|
| `00-本地改动-v29.patch` | 相对 ZWRT 上游基线的本地提交 diff（DTS、242 PCIe、驱动补丁、自建组件、构建文件），用于对照 |
| `01-本地改动-未提交-v31-33.patch` | v30 合并上游后到 v33 的增量：`zte-mtwifi-dat` 的 5G 分档与 2.4G 逻辑、`103` 补丁 |

> 这两个整包 diff 只作存档对照，直接 apply 到新版 ZWRT 大概率冲突，请按上面的单件补丁使用。
