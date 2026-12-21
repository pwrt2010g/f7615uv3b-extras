// SPDX-License-Identifier: GPL-2.0-or-later
'use strict';
'require view';
'require form';
'require fs';
'require uci';
'require poll';

function parseStatus(stdout) {
	var st = { peers: {} };

	String(stdout || '').trim().split(/\n/).forEach(function(line) {
		var p = line.indexOf('=');
		if (p <= 0)
			return;
		var k = line.substring(0, p), v = line.substring(p + 1);
		if (k === 'peer') {
			var f = v.split('|');
			if (f[0])
				st.peers[f[0].toUpperCase()] = {
					state: f[2] || 'unknown',
					rx: parseInt(f[3] || '0', 10) || 0
				};
		}
		else {
			st[k] = v;
		}
	});

	return st;
}

function peerStatusHtml(state) {
	switch (state) {
	case 'up':
		return '<span style="color:#2e7d32">已连接</span>';
	case 'disabled':
		return _('未启用');
	case 'absent':
		return '<span style="color:#ef6c00">等待应用</span>';
	default:
		return '<span style="color:#c62828">未连接</span>';
	}
}

return view.extend({
	load: function() {
		var self = this;

		return fs.exec('/usr/sbin/mesh-ctl', [ 'status' ]).then(function(res) {
			self.status = parseStatus(res.stdout);
		}).catch(function() {
			self.status = { peers: {} };
		});
	},

	render: function() {
		var m, s, o, self = this;

		m = new form.Map('mesh', _('Mesh 组网'),
			_('基于 WDS 的多节点组网。回传使用 WPA2-PSK 加密，各节点需设置相同的回传信道与 Mesh 密钥。'));

		s = m.section(form.NamedSection, 'main', 'mesh', _('组网设置'));
		s.anonymous = true;

		o = s.option(form.Flag, 'enabled', _('启用 Mesh 组网'));
		o.default = '0';
		o.rmempty = false;

		o = s.option(form.ListValue, 'role', _('节点角色'));
		o.value('main', _('主节点（接入光猫/上级路由）'));
		o.value('sub', _('子节点（扩展覆盖）'));
		o.default = 'main';
		o.rmempty = false;

		o = s.option(form.ListValue, 'backhaul', _('回传方式'));
		o.value('wired', _('有线回传'));
		o.value('2g', _('无线 2.4 GHz'));
		o.value('5g', _('无线 5 GHz'));
		o.default = 'wired';
		o.rmempty = false;

		o = s.option(form.ListValue, 'port', _('有线回传端口'),
			_('用于显示有线回传链路的连接状态。'));
		o.value('lan1', 'LAN1');
		o.value('lan2', 'LAN2');
		o.value('lan3', 'LAN3');
		o.value('lan4', 'LAN4');
		o.default = 'lan1';
		o.depends('backhaul', 'wired');

		o = s.option(form.Value, 'key', _('Mesh 密钥'),
			_('无线回传的 WPA2-PSK 密钥，8-63 位字符，主节点与子节点必须一致。'));
		o.password = true;
		o.placeholder = _('8-63 位字符');
		o.rmempty = false;
		o.depends('backhaul', '2g');
		o.depends('backhaul', '5g');
		o.validate = function(section_id, value) {
			if (!value)
				return true;
			if (value.length < 8 || value.length > 63)
				return _('密钥长度需为 8-63 位');
			return true;
		};

		o = s.option(form.Flag, 'sync', _('同步主节点 Wi-Fi 名称与密码'),
			_('子节点应用时尝试从主节点获取回传频段的 SSID 与密码（主节点需在线且可达）。'));
		o.default = '1';
		o.depends('role', 'sub');

		o = s.option(form.Flag, 'ieee80211k', _('802.11k 邻居报告'),
			_('帮助客户端快速发现邻近接入点。'));
		o.default = '1';
		o.rmempty = false;

		o = s.option(form.Flag, 'ieee80211r', _('802.11r 快速漫游'),
			_('启用 FT 快速切换，减少漫游断线时间。'));
		o.default = '1';
		o.rmempty = false;

		o = s.option(form.Flag, 'ieee80211v', _('802.11v 无线网络管理'),
			_('允许接入点引导客户端切换到更合适的节点。'));
		o.default = '1';
		o.rmempty = false;

		s = m.section(form.TypedSection, 'peer', _('回传对端设备'),
			_('主节点填写子节点的回传 MAC；子节点填写主节点的 MAC。无线回传时链路会显示在下方状态中。'));
		s.anonymous = true;
		s.addremove = true;

		o = s.option(form.Value, 'mac', _('对端 MAC 地址'));
		o.placeholder = 'AA:BB:CC:DD:EE:FF';
		o.rmempty = false;
		o.validate = function(section_id, value) {
			if (!/^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$/.test(value))
				return _('MAC 地址格式无效');
			return true;
		};

		o = s.option(form.Value, 'note', _('备注'));
		o.placeholder = _('可选');

		o = s.option(form.DummyValue, '_link', _('链路状态'));
		o.rawhtml = true;
		o.cfgvalue = function(section_id) {
			var mac = (uci.get('mesh', section_id, 'mac') || '').toUpperCase();
			var info = (self.status && self.status.peers) ? self.status.peers[mac] : null;

			if (!info)
				return '-';

			return '<span class="mesh-link" data-mac="%s">%s</span>'
				.format(mac, peerStatusHtml(info.state));
		};

		m.handleSaveApply = function(ev, mode) {
			var done = function() {
				document.removeEventListener('uci-applied', done);
				fs.exec('/usr/sbin/mesh-ctl', [ 'apply' ]);
			};

			document.addEventListener('uci-applied', done);

			return this.super('handleSaveApply', [ ev, mode ]);
		};

		return m.render().then(function(mapEl) {
			poll.add(function() {
				return fs.exec('/usr/sbin/mesh-ctl', [ 'status' ]).then(function(res) {
					var st = parseStatus(res.stdout);

					document.querySelectorAll('span.mesh-link').forEach(function(el) {
						var mac = (el.getAttribute('data-mac') || '').toUpperCase();
						var info = st.peers[mac];
						el.innerHTML = info ? peerStatusHtml(info.state) : '-';
					});
				}).catch(function() {});
			}, 10);

			return mapEl;
		});
	}
});
