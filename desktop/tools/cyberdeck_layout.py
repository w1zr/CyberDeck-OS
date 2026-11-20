"""CyberDeck desktop layouts: rebuilds the XFCE panels, window buttons and theme in one step.

Layouts are CyberDeck's own arrangements of stock XFCE parts. The "Mac-style" and
"Windows-style" layouts copy how those desktops are *arranged*; they use CyberDeck's logo
and open-source themes, never Apple or Microsoft logos, icons, fonts or artwork.
"""
import os
import shutil
import subprocess
import time

MARK = 'cyberdeck-mark'   # icon name; white mark on dark panels
LAUNCHERS = ['firefox', 'thunar', 'xfce4-terminal', 'code', 'cyberdeck-vscode', 'cyberdeck-appearance']

# p=6 top edge, p=10 bottom edge (XFCE panel position codes)
LAYOUTS = {
    'cyberdeck': {
        'title': 'CyberDeck',
        'about': 'One bottom bar: menu and apps on the left, tray and clock on the right.',
        'buttons': 'O|HMC', 'title_align': 'center', 'font': 'Noto Sans 10',
        'panels': [dict(pos='p=10;x=0;y=0', size=48, icon=40, length=100, auto=False, plugins=[
            ('whiskermenu', {}), 'LAUNCHERS', ('tasklist', {'show-labels': False}),
            ('separator', {'expand': True}), ('systray', {}), ('clock', 'time'), ('actions', {})])],
    },
    'mac': {
        'title': 'Mac-style',
        'about': 'Top bar with menu, tray and clock; a floating glass dock at the bottom; '
                 'window buttons on the left.',
        'buttons': 'CHM|', 'title_align': 'center', 'font': 'Inter 10',
        'panels': [
            dict(pos='p=6;x=0;y=0', size=28, icon=20, length=100, auto=False, plugins=[
                ('whiskermenu', {}), ('separator', {'expand': True}), ('systray', {}),
                ('clock', 'mac'), ('actions', {})]),
            dict(pos='p=10;x=0;y=0', size=60, icon=48, length=1, auto=True, dock=True, plugins=[
                'LAUNCHERS', ('separator', {'style': 1}), ('tasklist', {'show-labels': False})]),
        ],
    },
    'win11': {
        'title': 'Windows 11-style',
        'about': 'Centered taskbar with the start menu and apps in the middle, tray and '
                 'clock on the right.',
        'buttons': 'O|HMC', 'title_align': 'left', 'font': 'Noto Sans 10',
        'panels': [dict(pos='p=10;x=0;y=0', size=48, icon=32, length=100, auto=False, plugins=[
            ('separator', {'expand': True}), ('whiskermenu', {}), 'LAUNCHERS',
            ('tasklist', {'show-labels': False}), ('separator', {'expand': True}),
            ('systray', {}), ('clock', 'win'), ('showdesktop', {})])],
    },
    'win10': {
        'title': 'Windows 10-style',
        'about': 'Start menu on the left, taskbar buttons with names, tray and clock on '
                 'the right.',
        'buttons': 'O|HMC', 'title_align': 'left', 'font': 'Noto Sans 10',
        'panels': [dict(pos='p=10;x=0;y=0', size=40, icon=24, length=100, auto=False, plugins=[
            ('whiskermenu', {}), 'LAUNCHERS', ('tasklist', {'show-labels': True, 'expand': True}),
            ('systray', {}), ('clock', 'win'), ('showdesktop', {})])],
    },
    'classic': {
        'title': 'Classic',
        'about': 'Top bar with menu and clock, bottom bar with open windows.',
        'buttons': 'O|HMC', 'title_align': 'center', 'font': 'Noto Sans 10',
        'panels': [
            dict(pos='p=6;x=0;y=0', size=32, icon=24, length=100, auto=False, plugins=[
                ('whiskermenu', {'title': True}), 'LAUNCHERS', ('separator', {'expand': True}),
                ('systray', {}), ('clock', 'time'), ('actions', {})]),
            dict(pos='p=10;x=0;y=0', size=32, icon=22, length=100, auto=False, plugins=[
                ('tasklist', {'show-labels': True, 'expand': True})]),
        ],
    },
}

CLOCKS = {  # layout 1 = time over date, 3 = time only; {T} = the user's time format
    'time': {'digital-layout': 3, 'digital-time-format': '{T}'},
    'mac': {'digital-layout': 3, 'digital-time-format': '%a %b %-d  {T}'},
    'win': {'digital-layout': 1, 'digital-time-format': '{T}', 'digital-date-format': '%-m/%-d/%Y'},
}
TIME_FORMATS = {'12h': '%-I:%M %p', '24h': '%H:%M'}


def set_clock_format(fmt):
    """Switch every panel clock between 12-hour and 24-hour time."""
    t = TIME_FORMATS[fmt]
    out = subprocess.run(['xfconf-query', '-c', 'xfce4-panel', '-l', '-v'],
                         capture_output=True, text=True).stdout.splitlines()
    for line in out:
        parts = line.split(None, 1)
        if len(parts) == 2 and parts[0].endswith('/digital-time-format'):
            cur = parts[1]
            new = cur.replace('%H:%M', t).replace('%-I:%M %p', t)
            q('xfce4-panel', parts[0], ('string', new))


def q(channel, prop, *typed, create=True):
    """xfconf-query set; typed is a flat list of (type, value) pairs."""
    cmd = ['xfconf-query', '-c', channel, '-p', prop]
    if create:
        cmd.append('-n')
    if len(typed) > 1:
        cmd.append('-a')
    for t, v in typed:
        if t == 'bool':
            v = 'true' if v else 'false'
        cmd += ['-t', t, '-s', str(v)]
    subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def reset(channel, prop):
    subprocess.run(['xfconf-query', '-c', channel, '-p', prop, '-r', '-R'],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def desktop_file(name):
    for d in (os.path.expanduser('~/.local/share/applications'), '/usr/share/applications'):
        p = os.path.join(d, name + '.desktop')
        if os.path.exists(p):
            return p
    return None


# Taskbar items the user can pick (CyberDeck Appearance -> Taskbar), in display order.
TASKBAR_ITEMS = [
    # id,          label,              plugin spec,                                 default on
    ('menu',       'App menu',          ('whiskermenu', {}),                         True),
    ('pinned',     'Pinned apps',       'LAUNCHERS',                                 True),
    ('windows',    'Open windows',      ('tasklist', {'show-labels': False}),        True),
    ('workspaces', 'Workspaces',        ('pager', {}),                               False),
    ('cpu',        'CPU graph',         ('cpugraph', {}),                            False),
    ('netload',    'Network speed',     ('netload', {}),                             False),
    ('sysload',    'CPU and RAM bars',  ('systemload', {}),                          False),
    ('weather',    'Weather',           ('weather', {}),                             False),
    ('notes',      'Sticky notes',      ('notes', {}),                               False),
    ('keyboard',   'Keyboard layout',   ('xkb', {}),                                 False),
    ('tray',       'System tray',       ('systray', {}),                             True),
    ('clock',      'Clock',             ('clock', 'time'),                           True),
    ('date',       'Date under clock',  None,                                        False),
    ('desktop',    'Show desktop',      ('showdesktop', {}),                         False),
    ('power',      'Power button',      ('actions', {}),                             True),
]
LEFT_GROUP = ('menu', 'pinned', 'windows')
STYLES = {'bar': 'Full-width bar', 'centered': 'Centered (Windows 11-style)',
          'dock': 'Dock (macOS-style, only as wide as its icons)'}


def taskbar_layout(o):
    """A one-panel layout from the user's taskbar choices:
    o = {style, position, size, icon_size, labels, items: [ids]}."""
    items = set(o.get('items') or [i[0] for i in TASKBAR_ITEMS if i[3]])
    style = o.get('style', 'bar')
    plugins = []

    def spec(iid):
        for i in TASKBAR_ITEMS:
            if i[0] == iid and i[2] is not None:
                s = i[2]
                if iid == 'windows':
                    return ('tasklist', {'show-labels': bool(o.get('labels'))})
                if iid == 'clock':
                    return ('clock', 'win' if 'date' in items else 'time')
                return s
        return None

    left = [spec(i) for i in LEFT_GROUP if i in items]
    right = [spec(i[0]) for i in TASKBAR_ITEMS if i[0] in items and i[0] not in LEFT_GROUP and spec(i[0])]
    if style == 'centered':
        plugins = [('separator', {'expand': True})] + left + [('separator', {'expand': True})] + right
    elif style == 'dock':
        plugins = left + ([('separator', {'style': 1})] if right else []) + right
    else:
        plugins = left + [('separator', {'expand': True})] + right
    pos, _mode = POSITIONS.get(o.get('position', 'bottom'), POSITIONS['bottom'])
    size = int(o.get('size', 48))
    return {'panels': [dict(pos=pos, size=size, icon=int(o.get('icon_size', max(16, size - 8))),
                            length=1 if style == 'dock' else 100, auto=style == 'dock',
                            plugins=plugins)]}


def apply_taskbar(o, clock='12h'):
    apply_layout(taskbar_layout(o), 1.0, clock, window_buttons=False)
    set_position(o.get('position', 'bottom'))


def apply(layout_id, icon_scale=1.0, clock='12h'):
    apply_layout(LAYOUTS[layout_id], icon_scale, clock)


def apply_layout(lay, icon_scale=1.0, clock='12h', window_buttons=True):
    subprocess.run(['xfce4-panel', '--quit'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.5)
    reset('xfce4-panel', '/panels')
    reset('xfce4-panel', '/plugins')
    paneldir = os.path.expanduser('~/.config/xfce4/panel')
    if os.path.isdir(paneldir):
        for entry in os.listdir(paneldir):
            if entry.startswith(('launcher-', 'whiskermenu-')):
                shutil.rmtree(os.path.join(paneldir, entry), ignore_errors=True)

    pid = 1
    panel_ids = []
    for n, pan in enumerate(lay['panels'], start=1):
        panel_ids.append(n)
        base = f'/panels/panel-{n}'
        q('xfce4-panel', base + '/position', ('string', pan['pos']))
        q('xfce4-panel', base + '/position-locked', ('bool', True))
        q('xfce4-panel', base + '/size', ('uint', round(pan['size'] * icon_scale)))
        q('xfce4-panel', base + '/icon-size', ('uint', round(pan['icon'] * icon_scale)))
        q('xfce4-panel', base + '/length', ('uint', pan['length']))
        q('xfce4-panel', base + '/length-adjust', ('bool', pan['auto']))
        ids = []
        for item in pan['plugins']:
            items = [('launcher', l) for l in LAUNCHERS if desktop_file(l)] if item == 'LAUNCHERS' else [item]
            for kind, opts in items:
                ids.append(pid)
                p = f'/plugins/plugin-{pid}'
                q('xfce4-panel', p, ('string', kind))
                if kind == 'launcher':
                    d = os.path.join(paneldir, f'launcher-{pid}')
                    os.makedirs(d, exist_ok=True)
                    shutil.copy(desktop_file(opts), os.path.join(d, opts + '.desktop'))
                    subprocess.run(['xfconf-query', '-c', 'xfce4-panel', '-p', p + '/items', '-n', '-a',
                                    '-t', 'string', '-s', opts + '.desktop'],  # one-item string array
                                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                elif kind == 'whiskermenu':
                    q('xfce4-panel', p + '/button-icon', ('string', MARK))
                    q('xfce4-panel', p + '/show-button-title', ('bool', bool(opts.get('title'))))
                    q('xfce4-panel', p + '/button-title', ('string', 'Apps'))
                    q('xfce4-panel', p + '/item-icon-size', ('int', 4))
                    q('xfce4-panel', p + '/category-icon-size', ('int', 2))
                elif kind == 'tasklist':
                    q('xfce4-panel', p + '/show-labels', ('bool', opts.get('show-labels', False)))
                    q('xfce4-panel', p + '/grouping', ('uint', 1))
                    q('xfce4-panel', p + '/flat-buttons', ('bool', True))
                    q('xfce4-panel', p + '/show-handle', ('bool', False))
                elif kind == 'separator':
                    q('xfce4-panel', p + '/expand', ('bool', opts.get('expand', False)))
                    q('xfce4-panel', p + '/style', ('uint', opts.get('style', 0)))
                elif kind == 'systray':
                    q('xfce4-panel', p + '/icon-size', ('int', 22))
                    q('xfce4-panel', p + '/square-icons', ('bool', True))
                elif kind == 'pager':
                    q('xfce4-panel', p + '/rows', ('uint', 1))
                elif kind == 'clock':
                    for k, v in CLOCKS[opts].items():
                        if isinstance(v, str):
                            v = v.replace('{T}', TIME_FORMATS.get(clock, TIME_FORMATS['12h']))
                        q('xfce4-panel', p + '/' + k, ('uint' if isinstance(v, int) else 'string', v))
                pid += 1
        subprocess.run(['xfconf-query', '-c', 'xfce4-panel', '-p', base + '/plugin-ids', '-n', '-a']
                       + sum((['-t', 'int', '-s', str(i)] for i in ids), []),
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(['xfconf-query', '-c', 'xfce4-panel', '-p', '/panels', '-n', '-a']
                   + sum((['-t', 'int', '-s', str(i)] for i in panel_ids), []),
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    q('xfce4-panel', '/panels/dark-mode', ('bool', True))
    if window_buttons:   # presets also set window buttons and font; the Taskbar page doesn't
        q('xfwm4', '/general/button_layout', ('string', lay['buttons']))
        q('xfwm4', '/general/title_alignment', ('string', lay['title_align']))
        q('xsettings', '/Gtk/FontName', ('string', lay['font']))
    subprocess.Popen(['xfce4-panel'], start_new_session=True,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    subprocess.Popen(['cyberdeck-glass'], start_new_session=True)   # re-apply panel glass


# xfce4-panel snap positions: 1 = right edge, 5 = left edge, 6 = top, 10 = bottom (centered).
POSITIONS = {'bottom': ('p=10;x=0;y=0', 0), 'top': ('p=6;x=0;y=0', 0),
             'left': ('p=5;x=0;y=0', 2), 'right': ('p=1;x=0;y=0', 2)}   # mode 2 = vertical "deskbar"


def main_panel():
    """The panel with the task list (the taskbar), or the first panel."""
    out = subprocess.run(['xfconf-query', '-c', 'xfce4-panel', '-l', '-v'],
                         capture_output=True, text=True).stdout.splitlines()
    plugins = {}
    for line in out:
        parts = line.split(None, 1)
        if len(parts) == 2 and parts[0].count('/') == 2 and parts[0].startswith('/plugins/plugin-'):
            plugins[parts[0].rsplit('-', 1)[1]] = parts[1]
    ids = subprocess.run(['xfconf-query', '-c', 'xfce4-panel', '-p', '/panels'],
                         capture_output=True, text=True).stdout.split()[5:] or ['1']
    for pid in ids:
        r = subprocess.run(['xfconf-query', '-c', 'xfce4-panel', '-p', f'/panels/panel-{pid}/plugin-ids'],
                           capture_output=True, text=True).stdout.split()[5:]
        if any(plugins.get(i) == 'tasklist' for i in r):
            return pid
    return ids[0]


def set_position(where):
    """Move the taskbar to the bottom, top, left or right edge of the screen."""
    pos, mode = POSITIONS[where]
    p = f'/panels/panel-{main_panel()}'
    q('xfce4-panel', p + '/position', ('string', pos))
    q('xfce4-panel', p + '/mode', ('uint', mode))
    q('xfce4-panel', p + '/length', ('uint', 100))
    q('xfce4-panel', p + '/position-locked', ('bool', True))


def set_lock(minutes):
    """Lock the screen (password needed) after `minutes` idle; 0 turns idle locking off.
    Also locks before suspend. Uses xscreensaver, which XFCE's lock command (xflock4) calls."""
    path = os.path.expanduser('~/.xscreensaver')
    try:
        with open(path) as fh:
            lines = fh.read().splitlines()
    except OSError:
        lines = []
    want = {'mode': 'blank', 'lock': 'True' if minutes else 'False',
            'timeout': f'0:{max(minutes, 1):02d}:00', 'lockTimeout': '0:00:00'}
    out, seen = [], set()
    for ln in lines:
        key = ln.split(':', 1)[0].strip()
        if key in want:
            out.append(f'{key}:\t\t{want[key]}')
            seen.add(key)
        else:
            out.append(ln)
    out += [f'{k}:\t\t{v}' for k, v in want.items() if k not in seen]
    with open(path, 'w') as fh:
        fh.write('\n'.join(out) + '\n')
    subprocess.run(['xscreensaver-command', '-restart'], stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL)
    q('xfce4-session', '/shutdown/LockScreen', ('bool', True))
    q('xfce4-power-manager', '/xfce4-power-manager/lock-screen-suspend-hibernate', ('bool', True))


THEMES = {  # mode -> (GTK theme, xfwm4 theme, icon theme)
    'dark': ('Arc-Dark', 'Arc-Dark', 'Papirus-Dark'),
    'light': ('Arc-Lighter', 'Arc', 'Papirus-Light'),
}


def apply_theme(mode):
    gtk, wm, icons = THEMES[mode]
    q('xsettings', '/Net/ThemeName', ('string', gtk))
    q('xfwm4', '/general/theme', ('string', wm))
    q('xsettings', '/Net/IconThemeName', ('string', icons))
