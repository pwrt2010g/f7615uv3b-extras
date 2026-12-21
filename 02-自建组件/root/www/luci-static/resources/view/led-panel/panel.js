// SPDX-License-Identifier: GPL-2.0-or-later
'use strict';
'require view';
'require form';

return view.extend({
	render: function() {
		var m, s, o;

		m = new form.Map('led-panel', _('面板灯'),
			_('前面板 LED 设置。'));

		s = m.section(form.NamedSection, 'main', 'panel', _('光信号检测'));
		s.anonymous = true;

		o = s.option(form.Flag, 'los_detect', _('启用光信号检测'),
			_('开启：检测光信号，无光时亮红灯，有光时熄灭。关闭：不检测，红灯不亮。'));
		o.default = '1';
		o.rmempty = false;

		return m.render();
	}
});
