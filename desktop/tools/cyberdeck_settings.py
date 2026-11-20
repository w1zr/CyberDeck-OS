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
            'panel_style': 'graphite', 'lock_minutes': 10, 'taskbar_alpha': 0.55, 'taskbar': {}}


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


DATA = os.path.join(os.environ.get('XDG_DATA_HOME', os.path.expanduser('~/.local/share')), 'cyberdeck')
USER_PICTURES = os.path.join(DATA, 'wallpapers')   # pictures the user added
USER_VIDEOS = os.path.join(DATA, 'live')           # videos the user added
THUMBS = os.path.join(os.environ.get('XDG_CACHE_HOME', os.path.expanduser('~/.cache')), 'cyberdeck', 'thumbs')
PICTURE_EXT = ('.png', '.jpg', '.jpeg', '.webp', '.svg', '.bmp')
VIDEO_EXT = ('.mp4', '.m4v', '.webm', '.mkv', '.mov')


def video_still(path):
    """A still frame of a video (made once with ffmpegthumbnailer), used as its thumbnail and as
    the desktop backdrop under it."""
    os.makedirs(THUMBS, exist_ok=True)
    out = os.path.join(THUMBS, os.path.basename(path) + '.png')
    if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(path):
        import subprocess
        subprocess.run(['ffmpegthumbnailer', '-i', path, '-o', out, '-s', '0', '-t', '10%'],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return out


def user_wallpapers():
    out = []
    for folder, kind in ((USER_PICTURES, 'still'), (USER_VIDEOS, 'live')):
        try:
            names = sorted(os.listdir(folder), key=str.lower)
        except OSError:
            continue
        for n in names:
            p = os.path.join(folder, n)
            title = os.path.splitext(n)[0].replace('_', ' ').replace('-', ' ')
            if kind == 'still' and n.lower().endswith(PICTURE_EXT):
                out.append({'id': 'user-pic:' + n, 'title': title, 'still': p, 'user': True})
            elif kind == 'live' and n.lower().endswith(VIDEO_EXT):
                out.append({'id': 'user-vid:' + n, 'title': title, 'still': video_still(p),
                            'live': p, 'user': True})
    return out


def wallpapers():
    """[{id, title, still, live?, user?}] with absolute paths; the default CyberDeck wallpaper
    first, then CyberDeck's own, then the user's."""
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
    return out + user_wallpapers()


if __name__ == '__main__':   # cyberdeck_settings.py get <key>  (used by shell scripts)
    import sys
    if len(sys.argv) == 3 and sys.argv[1] == 'get':
        print(load().get(sys.argv[2], ''))
