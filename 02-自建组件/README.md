<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->
# 自建组件（overlay）

`root/` 对应路由器根目录 `/`，可直接覆盖到 `target/linux/zte/base-files/`，或打包进固件。

## 文件清单

| 路径 | 权限 | 作用 |
|---|---|---|
| `etc/config/mesh` | 644 | Mesh 默认配置（默认关闭） |
| `etc/config/led-panel` | 644 | LED 面板配置（灯位数量、亮度、测试开关） |
| `etc/init.d/led-panel` | 755 | LED 面板初始化/轮询服务 |
| `etc/init.d/rpcd-luci-watch` | 755 | rpcd 自愈：首次开机 luci ucode 权限异常时自动修复 644 并重启 rpcd |
| `etc/uci-defaults/97-zte-lan1-led` | 755 | 2.5G（lan1）指示灯随链路/流量联动 |
| `etc/uci-defaults/98-zte-wireless-cleanup` | 755 | 清理重复 SSID / 多余无线配置 |
| `etc/uci-defaults/99-zte-fix-rpcd-ucode-perms` | 755 | 固化 `/usr/share/rpcd/ucode/` 下脚本权限为 644 |
| `etc/rc.d/S95led-panel` | 链接 | → `../init.d/led-panel`，开机启动 LED 服务 |
| `etc/rc.d/S99rpcd-luci-watch` | 链接 | → `../init.d/rpcd-luci-watch`，开机启动 rpcd 自愈 |
| `usr/sbin/mesh-ctl` | 755 | Mesh 后端：主/子角色、回传方式、WDS 对端、K/R/V 同步、设备列表 |
| `usr/sbin/led-panel-scan` | 755 | 面板 LED 扫描/测试工具（配合全亮测试） |
| `usr/share/luci/menu.d/luci-app-mesh.json` | 644 | 「网络 → Mesh 组网」菜单 |
| `usr/share/luci/menu.d/luci-app-led-panel.json` | 644 | LED 面板菜单 |
| `usr/share/rpcd/acl.d/luci-app-mesh.json` | 644 | Mesh 页面 ACL |
| `usr/share/rpcd/acl.d/luci-app-led-panel.json` | 644 | LED 页面 ACL |
| `www/cgi-bin/mesh-info` | 755 | Mesh 状态查询 CGI（驱动接口无 WDS 链路状态，按 60 秒流量判定） |
| `www/luci-static/resources/view/mesh/mesh.js` | 644 | Mesh 页面前端 |
| `www/luci-static/resources/view/led-panel/panel.js` | 644 | LED 面板前端 |

## 注意

- 脚本必须 755，配置/JSON/页面 644；`rpcd` 会忽略 world-writable（666）的 ucode 脚本，表现为 LuCI 报 `Object not found`。
- Mesh 依赖 `zte-mtwifi-dat`（见 `03-构建集成/package/zte-mtwifi-support/files/`）生成 `WdsEnable` 等驱动参数，单独拷本目录不会生效。
- 两台设备默认 LAN IP 都是 `192.168.2.1`，组 Mesh 前把子节点改成 `192.168.2.2` 并关 DHCP。
