"""Shared settings for the CyberDeck appearance tools.

System defaults: /etc/cyberdeck/appearance.json. Per-user: ~/.config/cyberdeck/appearance.json.
"""
import json
import os

SYSTEM = '/etc/cyberdeck/appearance.json'
USER = os.path.join(os.environ.get('XDG_CONFIG_HOME', os.path.expanduser('~/.config')),
                    'cyberdeck', 'appearance.json')
WALLPAPER_DIR = '/usr/share/backgrounds/cyberdeck'
GLASS_LEVELS = ('off', 'glass', 'liquid')
DEFAULTS = {'glass': 'glass', 'transparency': 0.80, 'live': None,
            'layout': 'cyberdeck', 'theme': 'dark', 'icon_scale': 1.0, 'clock': '12h',
            'panel_style': 'graphite', 'lock_minutes': 10}


def load():
    cfg = dict(DEFAULTS)
    for path in (SYSTEM, USER):
        try:
            with open(path) as fh:
                cfg.update(json.load(fh))
        except (OSError, ValueError):
            pass
    if cfg['glass'] is True:
        cfg['glass'] = 'glass'
    elif cfg['glass'] in (False, None) or cfg['glass'] not in GLASS_LEVELS:
        cfg['glass'] = 'off' if cfg['glass'] in (False, None) else 'glass'
    return cfg


def save(cfg):
    os.makedirs(os.path.dirname(USER), exist_ok=True)
    tmp = USER + '.tmp'
    with open(tmp, 'w') as fh:
        json.dump(cfg, fh, indent=1)
    os.replace(tmp, USER)


def wallpapers():
    """[{id, title, still, live?}] with absolute paths; the default CyberDeck wallpaper first."""
    out = [{'id': 'cyberdeck', 'title': 'CyberDeck', 'still': os.path.join(WALLPAPER_DIR, 'wallpaper.png')}]
    try:
        with open(os.path.join(WALLPAPER_DIR, 'wallpapers.json')) as fh:
            for e in json.load(fh):
                e = dict(e)
                e['still'] = os.path.join(WALLPAPER_DIR, e['still'])
                if e.get('live'):
                    e['live'] = os.path.join(WALLPAPER_DIR, 'live', e['live'])
                out.append(e)
    except (OSError, ValueError):
        pass
    return out


if __name__ == '__main__':   # cyberdeck_settings.py get <key>  (used by shell scripts)
    import sys
    if len(sys.argv) == 3 and sys.argv[1] == 'get':
        print(load().get(sys.argv[2], ''))
