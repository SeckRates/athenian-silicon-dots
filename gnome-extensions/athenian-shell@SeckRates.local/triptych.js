import Clutter from 'gi://Clutter';
import GLib from 'gi://GLib';
import Pango from 'gi://Pango';
import Shell from 'gi://Shell';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

import {PINNED_APPS, TOGGLE_SCRIPT, fileIcon, spawnDetached} from './utils.js';

const DOCK_WIDTH = 82;

export class TriptychOverlay {
    constructor(onOpenNativeOverview = null) {
        this._onOpenNativeOverview = onOpenNativeOverview;
        this._scrim = null;
        this._grab = null;
        this._isOpen = false;
        this._isLight = false;
        this._appRows = [];
        this._filteredItems = [];
        this._bars = {};
    }

    enable(isLight) {
        this._isLight = isLight;
        this._scrim = new St.BoxLayout({
            style_class: 'athenian-triptych-scrim',
            reactive: true,
            visible: false,
            x_align: Clutter.ActorAlign.CENTER,
            y_align: Clutter.ActorAlign.CENTER,
        });
        if (isLight)
            this._scrim.add_style_class_name('light');

        this._scrim.connect('button-press-event', (_a, event) => {
            if (event.get_source() === this._scrim) {
                this.close();
                return Clutter.EVENT_STOP;
            }
            return Clutter.EVENT_PROPAGATE;
        });

        this._scrim.connect('key-press-event', (_a, event) => {
            const sym = event.get_key_symbol();
            if (
                sym === Clutter.KEY_Escape ||
                sym === Clutter.KEY_Super_L ||
                sym === Clutter.KEY_Super_R
            ) {
                this.close();
                return Clutter.EVENT_STOP;
            }
            return Clutter.EVENT_PROPAGATE;
        });

        const row = new St.BoxLayout({
            style_class: 'athenian-triptych-row',
            x_align: Clutter.ActorAlign.CENTER,
            y_align: Clutter.ActorAlign.CENTER,
        });

        row.add_child(this._buildLeftArch());
        row.add_child(this._buildCenterArch());
        row.add_child(this._buildRightArch());
        this._scrim.add_child(row);

        Main.layoutManager.uiGroup.add_child(this._scrim);
        this._refreshAppList('');
    }

    _buildLeftArch() {
        const arch = new St.BoxLayout({
            style_class: 'athenian-arch athenian-arch-side',
            orientation: Clutter.Orientation.VERTICAL,
        });

        const header = new St.BoxLayout({
            style_class: 'athenian-arch-header',
            orientation: Clutter.Orientation.VERTICAL,
            x_align: Clutter.ActorAlign.CENTER,
        });
        header.add_child(fileIcon('arch_silicon_logo.png', 48));
        header.add_child(new St.Label({
            style_class: 'athenian-arch-title',
            text: 'ATHENIAN ARCH',
            x_align: Clutter.ActorAlign.CENTER,
        }));
        arch.add_child(header);

        this._searchEntry = new St.Entry({
            style_class: 'athenian-search-entry',
            hint_text: 'Search applications...',
            can_focus: true,
        });
        this._searchEntry.clutter_text.connect('text-changed', () => {
            this._refreshAppList(this._searchEntry.get_text());
        });
        this._searchEntry.clutter_text.connect('activate', () => {
            if (this._filteredItems.length > 0) {
                this._filteredItems[0].launch();
                this.close();
            }
        });
        arch.add_child(this._searchEntry);

        this._appScroll = new St.ScrollView({
            style_class: 'athenian-app-scroll',
            hscrollbar_policy: St.PolicyType.NEVER,
            vscrollbar_policy: St.PolicyType.AUTOMATIC,
            clip_to_allocation: true,
            y_expand: true,
        });
        this._appList = new St.BoxLayout({
            style_class: 'athenian-app-list',
            orientation: Clutter.Orientation.VERTICAL,
        });
        this._appScroll.set_child(this._appList);
        arch.add_child(this._appScroll);

        arch.add_child(new St.Label({
            style_class: 'athenian-arch-pedestal',
            text: 'APPLICATIONS',
            x_align: Clutter.ActorAlign.CENTER,
        }));
        return arch;
    }

    _buildCenterArch() {
        const arch = new St.BoxLayout({
            style_class: 'athenian-arch athenian-arch-center',
            orientation: Clutter.Orientation.VERTICAL,
            x_align: Clutter.ActorAlign.CENTER,
        });

        const templeStack = new St.Widget({
            style_class: 'athenian-temple-stack',
            layout_manager: new Clutter.BinLayout(),
            x_align: Clutter.ActorAlign.CENTER,
            y_align: Clutter.ActorAlign.CENTER,
        });
        templeStack.add_child(new St.Widget({
            style_class: 'athenian-socrates-bg',
            x_align: Clutter.ActorAlign.CENTER,
            y_align: Clutter.ActorAlign.START,
        }));
        templeStack.add_child(new St.Widget({
            style_class: 'athenian-temple-frame',
            x_expand: true,
            y_expand: true,
        }));
        arch.add_child(templeStack);

        arch.add_child(new St.Label({
            style_class: 'athenian-center-plaque',
            text: 'SECKRATES',
            x_align: Clutter.ActorAlign.CENTER,
        }));

        const actions = new St.BoxLayout({
            style_class: 'athenian-quick-actions',
            x_align: Clutter.ActorAlign.CENTER,
        });
        const actionDefs = [
            {icon: 'system-lock-screen-symbolic', fn: () => spawnDetached(['loginctl', 'lock-session'])},
            {icon: 'weather-clear-night-symbolic', fn: () => spawnDetached([TOGGLE_SCRIPT, 'toggle'])},
            {icon: 'view-grid-symbolic', fn: () => this._onOpenNativeOverview?.()},
            {icon: 'preferences-system-symbolic', fn: () => spawnDetached(['gnome-control-center'])},
            {icon: 'system-log-out-symbolic', fn: () => spawnDetached(['gnome-session-quit', '--logout', '--no-prompt'])},
            {icon: 'system-shutdown-symbolic', fn: () => spawnDetached(['gnome-session-quit', '--power-off'])},
        ];
        for (const a of actionDefs) {
            const btn = new St.Button({
                style_class: 'athenian-action-btn',
                child: new St.Icon({icon_name: a.icon, icon_size: 16}),
                can_focus: true,
            });
            btn.connect('clicked', () => {
                this.close();
                a.fn();
            });
            actions.add_child(btn);
        }
        arch.add_child(actions);
        return arch;
    }

    _buildRightArch() {
        const arch = new St.BoxLayout({
            style_class: 'athenian-arch athenian-arch-side',
            orientation: Clutter.Orientation.VERTICAL,
        });

        const dateBox = new St.BoxLayout({
            style_class: 'athenian-arch-header',
            orientation: Clutter.Orientation.VERTICAL,
            x_align: Clutter.ActorAlign.CENTER,
        });
        this._dayNumLabel = new St.Label({
            style_class: 'athenian-right-day',
            text: '01',
            x_align: Clutter.ActorAlign.CENTER,
        });
        this._monthLabel = new St.Label({
            style_class: 'athenian-arch-title',
            text: 'JANUARY',
            x_align: Clutter.ActorAlign.CENTER,
        });
        this._fullDateLabel = new St.Label({
            style_class: 'athenian-right-sub',
            text: 'Monday · 00:00',
            x_align: Clutter.ActorAlign.CENTER,
        });
        dateBox.add_child(this._dayNumLabel);
        dateBox.add_child(this._monthLabel);
        dateBox.add_child(this._fullDateLabel);
        arch.add_child(dateBox);

        const metrics = new St.BoxLayout({
            style_class: 'athenian-metrics-box',
            orientation: Clutter.Orientation.VERTICAL,
            y_expand: true,
        });

        for (const key of ['cpu', 'vram', 'ram']) {
            const lbl = new St.Label({
                style_class: 'athenian-metric-label',
                text: `${key.toUpperCase()}: --`,
            });
            lbl.clutter_text.ellipsize = Pango.EllipsizeMode.END;
            const track = new St.Widget({style_class: 'athenian-meter-track'});
            const fill = new St.Widget({style_class: `athenian-meter-fill athenian-meter-${key}`});
            fill.set_width(12);
            track.add_child(fill);
            metrics.add_child(lbl);
            metrics.add_child(track);
            this._bars[key] = {lbl, fill, track};
        }

        this._dockerLabel = new St.Label({style_class: 'athenian-kv-label', text: 'DOCKER:  --'});
        this._tunnelLabel = new St.Label({style_class: 'athenian-kv-label', text: 'TUNNEL:  --'});
        this._uptimeLabel = new St.Label({style_class: 'athenian-kv-label', text: 'UPTIME:  --'});
        this._dockerLabel.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        this._tunnelLabel.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        this._uptimeLabel.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        metrics.add_child(this._dockerLabel);
        metrics.add_child(this._tunnelLabel);
        metrics.add_child(this._uptimeLabel);

        // Now Playing Card
        const npCard = new St.BoxLayout({
            style_class: 'athenian-np-card',
            y_align: Clutter.ActorAlign.CENTER,
        });
        npCard.add_child(fileIcon('now_playing_icon.png', 36, 'athenian-np-icon'));
        const npText = new St.BoxLayout({
            orientation: Clutter.Orientation.VERTICAL,
            x_expand: true,
            y_align: Clutter.ActorAlign.CENTER,
        });
        npText.add_child(new St.Label({style_class: 'athenian-np-head', text: 'NOW PLAYING'}));
        this._npTitle = new St.Label({style_class: 'athenian-np-title', text: 'Idle'});
        this._npTitle.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        npText.add_child(this._npTitle);
        npCard.add_child(npText);

        const playBtn = new St.Button({
            style_class: 'athenian-np-btn',
            child: new St.Icon({icon_name: 'media-playback-start-symbolic', icon_size: 14}),
            can_focus: true,
        });
        playBtn.connect('clicked', () => spawnDetached(['playerctl', 'play-pause']));
        const nextBtn = new St.Button({
            style_class: 'athenian-np-btn',
            child: new St.Icon({icon_name: 'media-skip-forward-symbolic', icon_size: 14}),
            can_focus: true,
        });
        nextBtn.connect('clicked', () => spawnDetached(['playerctl', 'next']));
        npCard.add_child(playBtn);
        npCard.add_child(nextBtn);
        metrics.add_child(npCard);

        arch.add_child(metrics);

        arch.add_child(new St.Label({
            style_class: 'athenian-arch-pedestal',
            text: 'CORE SYSTEM',
            x_align: Clutter.ActorAlign.CENTER,
        }));
        return arch;
    }

    _updateSocratesImage() {
        // Socrates portrait and temple frame swap via .light CSS rules
    }

    _refreshAppList(query) {
        if (!this._appList)
            return;
        this._appList.destroy_all_children();
        this._filteredItems = [];
        const q = (query || '').trim().toLowerCase();

        const pinnedMatches = PINNED_APPS.filter(
            a => !q || a.name.toLowerCase().includes(q) || a.subtitle.toLowerCase().includes(q)
        );
        for (const app of pinnedMatches) {
            this._filteredItems.push({
                name: app.name,
                subtitle: app.subtitle,
                iconActor: () => fileIcon(app.icon, 28),
                launch: () => spawnDetached(app.cmd),
            });
        }

        if (q.length > 0) {
            const sysApps = Shell.AppSystem.get_default().get_installed();
            for (const info of sysApps) {
                if (!info.should_show())
                    continue;
                const name = info.get_display_name() || info.get_name() || '';
                if (!name.toLowerCase().includes(q))
                    continue;
                if (this._filteredItems.some(it => it.name.toLowerCase() === name.toLowerCase()))
                    continue;
                this._filteredItems.push({
                    name,
                    subtitle: 'APPLICATION',
                    iconActor: () => new St.Icon({
                        gicon: info.get_icon(),
                        icon_size: 28,
                    }),
                    launch: () => {
                        try {
                            info.launch([], null);
                        } catch (_err) {
                            // ignore
                        }
                    },
                });
                if (this._filteredItems.length >= 24)
                    break;
            }
        }

        for (const item of this._filteredItems) {
            const btn = new St.Button({
                style_class: 'athenian-app-row',
                can_focus: true,
                x_expand: true,
            });
            const row = new St.BoxLayout({
                y_align: Clutter.ActorAlign.CENTER,
                x_expand: true,
            });
            const ic = item.iconActor();
            ic.y_align = Clutter.ActorAlign.CENTER;
            row.add_child(ic);
            const textCol = new St.BoxLayout({
                orientation: Clutter.Orientation.VERTICAL,
                style_class: 'athenian-app-text',
                x_expand: true,
            });
            const nameLbl = new St.Label({style_class: 'athenian-app-name', text: item.name});
            const subLbl = new St.Label({style_class: 'athenian-app-sub', text: item.subtitle});
            nameLbl.clutter_text.ellipsize = Pango.EllipsizeMode.END;
            subLbl.clutter_text.ellipsize = Pango.EllipsizeMode.END;
            textCol.add_child(nameLbl);
            textCol.add_child(subLbl);
            row.add_child(textCol);
            btn.set_child(row);
            btn.connect('clicked', () => {
                item.launch();
                this.close();
            });
            this._appList.add_child(btn);
        }
    }

    updateTelemetry(data) {
        if (!this._scrim)
            return;
        const now = GLib.DateTime.new_now_local();
        if (now && this._dayNumLabel) {
            this._dayNumLabel.text = now.format('%d');
            this._monthLabel.text = (now.format('%B') || '').toUpperCase();
            this._fullDateLabel.text = now.format('%A · %H:%M');
        }

        const setBar = (key, pct, text) => {
            const b = this._bars[key];
            if (!b)
                return;
            b.lbl.text = text;
            const clamped = Math.max(2, Math.min(100, Number(pct) || 0));
            b.fill.set_width(Math.round((320 * clamped) / 100));
        };

        if (data.sys) {
            setBar('cpu', data.sys.cpu_pct, `CPU: ${data.sys.cpu_name}  [ ${data.sys.cpu_pct}% ]`);
            setBar('ram', data.sys.ram_pct, `RAM: ${data.sys.ram_used_gb} / ${data.sys.ram_total_gb} GiB  [ ${data.sys.ram_pct}% ]`);
            if (this._uptimeLabel)
                this._uptimeLabel.text = `UPTIME:  ${data.sys.uptime}`;
            if (this._npTitle)
                this._npTitle.text = data.sys.media || 'Idle';
        }
        if (data.gpu) {
            setBar('vram', data.gpu.pct, `VRAM: ${data.gpu.used_gb}G / ${data.gpu.total_gb}G  ${data.gpu.temp}°C`);
        }
        if (data.docker && this._dockerLabel)
            this._dockerLabel.text = `DOCKER:  ${data.docker.label}`;
        if (data.tunnel && this._tunnelLabel)
            this._tunnelLabel.text = `TUNNEL:  ${data.tunnel.status}`;
    }

    setTheme(isLight) {
        this._isLight = isLight;
        if (this._scrim) {
            if (isLight)
                this._scrim.add_style_class_name('light');
            else
                this._scrim.remove_style_class_name('light');
        }
        this._updateSocratesImage();
    }

    open() {
        if (this._isOpen || !this._scrim)
            return;
        const mon = Main.layoutManager.primaryMonitor;
        if (mon) {
            const panelH = Main.panel.height || 34;
            this._scrim.set_position(mon.x + DOCK_WIDTH, mon.y + panelH);
            this._scrim.set_size(
                Math.max(600, mon.width - DOCK_WIDTH),
                Math.max(400, mon.height - panelH)
            );
        }
        this._isOpen = true;
        this._scrim.visible = true;
        this._grab = Main.pushModal(this._scrim);
        this._searchEntry.set_text('');
        this._refreshAppList('');
        this._searchEntry.grab_key_focus();
    }

    close() {
        if (!this._isOpen || !this._scrim)
            return;
        this._isOpen = false;
        this._scrim.visible = false;
        if (this._grab) {
            Main.popModal(this._grab);
            this._grab = null;
        }
    }

    toggle() {
        if (this._isOpen)
            this.close();
        else
            this.open();
    }

    disable() {
        this.close();
        if (this._scrim) {
            this._scrim.get_parent()?.remove_child(this._scrim);
            this._scrim.destroy();
            this._scrim = null;
        }
        this._bars = {};
        this._filteredItems = [];
    }
}
