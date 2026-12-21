<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->
# 构建集成文件

按目录名放回 ZWRT 源码树 `package/zte/`，再 `make` 即可。

| 文件 | 目标位置 | 权限 | 说明 |
|---|---|---|---|
| `package/zte-mt7916-mtwifi/Makefile` | `package/zte/zte-mt7916-mtwifi/Makefile` | 644 | 打开 WOE / DBDC / WNM 等编译开关，接入本地补丁 |
| `package/zte-mtwifi-support/Makefile` | `package/zte/zte-mtwifi-support/Makefile` | 644 | 安装 `zte-mtwifi-txpower-boost` 等新增脚本 |
| `package/zte-mtwifi-support/files/zte-mtwifi-dat` | 同路径 | 755 | 核心：按 UCI 生成 `DBDC_card0.dat`。含 Mesh/WDS、802.11k/r/v（RRMEnable/WNMEnable/FtSupport）、2.4G 自动信道、5G 按带宽分档的国家码映射 |
| `package/zte-mtwifi-support/files/zte-mtwifi-txpower-boost` | 同路径 | 755 | 功率上报调整（页面显示 34 dBm，真实射频仍受 PA 限制） |
| `package/zte-mtwifi-support/files/11-zte-mtwifi-caldata` | 同路径 | 755 | 首次开机按 LAN MAC 派生唯一双频 Wi-Fi MAC（解决两台设备 BSSID 冲突） |
| `package/zte-mtwifi-support/files/81_zte_mtwifi_caldata` | 同路径 | 755 | caldata 兼容入口 |
| `package/zte-mtwifi-support/files/mtwifi.netifd` | 同路径 | 644 | netifd 脚本，管理 ra0/rax0 与 WDS 接口 |
| `package/zte-pon-tools/files/99-zte-onu-network` | 同路径 | 755 | 首次开机默认 LAN IP 设为 192.168.2.1 |
| `package/luci-app-zte-mtwifi/mtwifi.js` | `package/zte/luci-app-zte-mtwifi/htdocs/luci-static/resources/view/network/mtwifi.js` | 644 | 「无线 MTK」页面，含功率显示、K/R/V 开关 |

## 5G 分档规则（`zte-mtwifi-dat` 内实现）

- HE160 → US Region 2（36-64），自动选信道并 160MHz，开机/换信道需 65 秒 CAC
- HE80 / HE40 / HE20 → US Region 4（149-165），自动选信道，无 CAC
- 2.4G 自动信道：优先 40MHz，中心信道失败先反向扩展，仍失败才 20MHz（配合 `103` 补丁）
