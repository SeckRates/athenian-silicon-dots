import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';

export const HOME_DIR = GLib.get_home_dir();
export const ASSETS_DIR = `${HOME_DIR}/.config/athenian/assets`;
export const SCRIPTS_DIR = `${HOME_DIR}/.config/scripts/telemetry`;
export const TOGGLE_SCRIPT = `${HOME_DIR}/.config/hypr/scripts/toggle_theme.sh`;
export const TRIPTYCH_TRIGGER_PATH = '/tmp/athenian-gnome-triptych';

export const SCENES = [
    '01 : DEV',
    '02 : SEO',
    '03 : LAB',
    '04 : GFX',
    '05 : PLAY',
    '06 : FFA',
];

export const PINNED_APPS = [
    {
        name: 'Chrome',
        subtitle: 'WEB BROWSER',
        icon: 'icons/chrome.png',
        cmd: ['google-chrome-stable'],
        dock: true,
    },
    {
        name: 'Kitty',
        subtitle: 'TERMINAL EMULATOR',
        icon: 'icons/kitty.png',
        cmd: ['kitty'],
        dock: true,
    },
    {
        name: 'OBS Studio',
        subtitle: 'STREAMING',
        icon: 'icons/obs.png',
        cmd: ['obs'],
        dock: true,
    },
    {
        name: 'VS Code',
        subtitle: 'CODE EDITOR',
        icon: 'icons/vscode.png',
        cmd: ['code'],
        dock: true,
    },
    {
        name: 'Files',
        subtitle: 'FILE MANAGER',
        icon: 'icons/nautilus.png',
        cmd: ['nautilus'],
        dock: true,
    },
    {
        name: 'Vesktop',
        subtitle: 'COMMUNICATION (DISCORD)',
        icon: 'icons/vesktop.png',
        cmd: ['vesktop'],
        dock: true,
    },
    {
        name: 'Docker Mgr',
        subtitle: 'CONTAINERS',
        icon: 'icons/docker.png',
        cmd: ['kitty', '-e', 'docker', 'ps'],
        dock: false,
    },
    {
        name: 'Hubstaff',
        subtitle: 'TIME TRACKER',
        icon: 'icons/hubstaff.png',
        cmd: [`${HOME_DIR}/Hubstaff/HubstaffClient.bin.x86_64`],
        dock: false,
    },
    {
        name: 'Slack',
        subtitle: 'TEAM CHAT',
        icon: 'icons/slack.png',
        cmd: ['slack'],
        dock: true,
    },
    {
        name: 'Spotify',
        subtitle: 'MUSIC STREAMING',
        icon: 'icons/spotify.png',
        cmd: ['spotify'],
        dock: true,
    },
    {
        name: 'Athenian Music',
        subtitle: 'MPV YOUTUBE PLAYLIST',
        icon: 'icons/ytmusic.png',
        cmd: [`${HOME_DIR}/.local/bin/athenian-music`],
        dock: true,
    },
];

export function runAsync(argv) {
    return new Promise((resolve) => {
        try {
            const proc = Gio.Subprocess.new(
                argv,
                Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE
            );
            proc.communicate_utf8_async(null, null, (p, res) => {
                try {
                    const [ok, stdout] = p.communicate_utf8_finish(res);
                    resolve(ok && stdout ? stdout.trim() : '');
                } catch (_err) {
                    resolve('');
                }
            });
        } catch (_err) {
            resolve('');
        }
    });
}

export function spawnDetached(argv) {
    try {
        Gio.Subprocess.new(argv, Gio.SubprocessFlags.NONE);
    } catch (err) {
        logError(err, `athenian-shell: failed to spawn ${argv.join(' ')}`);
    }
}

export function fileIcon(relPath, size, styleClass = '') {
    const full = `${ASSETS_DIR}/${relPath}`;
    try {
        const gicon = Gio.icon_new_for_string(full);
        return new St.Icon({
            gicon,
            icon_size: size,
            style_class: styleClass,
        });
    } catch (_err) {
        return new St.Icon({
            icon_name: 'application-x-executable-symbolic',
            icon_size: size,
            style_class: styleClass,
        });
    }
}

export function safeJson(text, fallback) {
    if (!text)
        return fallback;
    try {
        return JSON.parse(text);
    } catch (_err) {
        return fallback;
    }
}
