import Clutter from 'gi://Clutter';
import GLib from 'gi://GLib';
import Pango from 'gi://Pango';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

import {PINNED_APPS, fileIcon, spawnDetached} from './utils.js';

const DOCK_WIDTH = 82;

export class PillarDock {
    constructor(onToggleTriptych) {
        this._onToggleTriptych = onToggleTriptych;
        this._dock = null;
        this._clockTimerId = null;
        this._monitorsChangedId = null;
    }

    enable(isLight) {
        this._dock = new St.BoxLayout({
            style_class: 'athenian-pillar-dock',
            orientation: Clutter.Orientation.VERTICAL,
            reactive: true,
            x_align: Clutter.ActorAlign.FILL,
            y_align: Clutter.ActorAlign.FILL,
        });
        if (isLight)
            this._dock.add_style_class_name('light');

        // Top: Sundial + Live Clock
        const clockBox = new St.BoxLayout({
            style_class: 'athenian-dock-clock',
            orientation: Clutter.Orientation.VERTICAL,
            x_expand: true,
            x_align: Clutter.ActorAlign.CENTER,
        });
        const sundialIcon = fileIcon('icons/sundial.png', 28, 'athenian-dock-sundial');
        sundialIcon.x_align = Clutter.ActorAlign.CENTER;
        sundialIcon.y_align = Clutter.ActorAlign.CENTER;
        clockBox.add_child(sundialIcon);
        this._timeLabel = new St.Label({
            style_class: 'athenian-dock-time',
            text: '00:00',
            x_align: Clutter.ActorAlign.CENTER,
        });
        this._dateLabel = new St.Label({
            style_class: 'athenian-dock-date',
            text: 'DAY 01',
            x_align: Clutter.ActorAlign.CENTER,
        });
        clockBox.add_child(this._timeLabel);
        clockBox.add_child(this._dateLabel);
        this._dock.add_child(clockBox);

        // Top spacer
        const topSpacer = new St.Widget({y_expand: true});
        this._dock.add_child(topSpacer);

        // Center: Arch Logo + Pinned Medallions
        const iconsBox = new St.BoxLayout({
            style_class: 'athenian-dock-icons',
            orientation: Clutter.Orientation.VERTICAL,
            x_expand: true,
            x_align: Clutter.ActorAlign.CENTER,
        });

        const archIcon = fileIcon('arch_silicon_logo.png', 36);
        archIcon.x_align = Clutter.ActorAlign.CENTER;
        archIcon.y_align = Clutter.ActorAlign.CENTER;
        const archBtn = new St.Button({
            style_class: 'athenian-dock-btn athenian-dock-arch-btn',
            child: archIcon,
            can_focus: true,
            x_align: Clutter.ActorAlign.CENTER,
        });
        archBtn.connect('clicked', () => this._onToggleTriptych());
        iconsBox.add_child(archBtn);

        const sep = new St.Widget({
            style_class: 'athenian-dock-sep',
            x_align: Clutter.ActorAlign.CENTER,
        });
        iconsBox.add_child(sep);

        for (const app of PINNED_APPS.filter(a => a.dock)) {
            const ic = fileIcon(app.icon, 36);
            ic.x_align = Clutter.ActorAlign.CENTER;
            ic.y_align = Clutter.ActorAlign.CENTER;
            const btn = new St.Button({
                style_class: 'athenian-dock-btn',
                child: ic,
                can_focus: true,
                x_align: Clutter.ActorAlign.CENTER,
            });
            btn.connect('clicked', () => spawnDetached(app.cmd));
            iconsBox.add_child(btn);
        }
        this._dock.add_child(iconsBox);

        // Bottom spacer
        const botSpacer = new St.Widget({y_expand: true});
        this._dock.add_child(botSpacer);

        // Bottom Pedestal: SR Medallion + SECKRATES
        const pedBtn = new St.Button({
            style_class: 'athenian-dock-pedestal',
            can_focus: true,
            x_expand: true,
            x_align: Clutter.ActorAlign.CENTER,
        });
        const pedBox = new St.BoxLayout({
            orientation: Clutter.Orientation.VERTICAL,
            x_expand: true,
            x_align: Clutter.ActorAlign.CENTER,
        });
        const srIcon = fileIcon('sr_medallion.png', 38, 'athenian-dock-sr');
        srIcon.x_align = Clutter.ActorAlign.CENTER;
        srIcon.y_align = Clutter.ActorAlign.CENTER;
        pedBox.add_child(srIcon);
        const pedLabel = new St.Label({
            style_class: 'athenian-dock-ped-label',
            text: 'SECKRATES',
            x_align: Clutter.ActorAlign.CENTER,
        });
        pedLabel.clutter_text.ellipsize = Pango.EllipsizeMode.NONE;
        pedBox.add_child(pedLabel);
        pedBtn.set_child(pedBox);
        pedBtn.connect('clicked', () => this._onToggleTriptych());
        this._dock.add_child(pedBtn);

        Main.layoutManager.addChrome(this._dock, {
            affectsStruts: true,
            trackFullscreen: true,
        });

        this._monitorsChangedId = Main.layoutManager.connect(
            'monitors-changed',
            () => this._layout()
        );
        this._layout();
        this._updateClock();
        this._clockTimerId = GLib.timeout_add_seconds(
            GLib.PRIORITY_DEFAULT,
            10,
            () => {
                this._updateClock();
                return GLib.SOURCE_CONTINUE;
            }
        );
    }

    _layout() {
        if (!this._dock)
            return;
        const mon = Main.layoutManager.primaryMonitor;
        if (!mon)
            return;
        const panelH = Main.panel.height || 34;
        this._dock.set_position(mon.x, mon.y + panelH);
        this._dock.set_size(DOCK_WIDTH, Math.max(200, mon.height - panelH));
    }

    _updateClock() {
        const now = GLib.DateTime.new_now_local();
        if (!now || !this._timeLabel || !this._dateLabel)
            return;
        this._timeLabel.text = now.format('%H:%M');
        this._dateLabel.text = (now.format('%a %d') || '').toUpperCase();
    }

    setTheme(isLight) {
        if (!this._dock)
            return;
        if (isLight)
            this._dock.add_style_class_name('light');
        else
            this._dock.remove_style_class_name('light');
    }

    disable() {
        if (this._clockTimerId) {
            GLib.source_remove(this._clockTimerId);
            this._clockTimerId = null;
        }
        if (this._monitorsChangedId) {
            Main.layoutManager.disconnect(this._monitorsChangedId);
            this._monitorsChangedId = null;
        }
        if (this._dock) {
            Main.layoutManager.removeChrome(this._dock);
            this._dock.destroy();
            this._dock = null;
        }
        this._timeLabel = null;
        this._dateLabel = null;
    }
}
