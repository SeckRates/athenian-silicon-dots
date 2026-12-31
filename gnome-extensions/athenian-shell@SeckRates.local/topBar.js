import Clutter from 'gi://Clutter';
import Pango from 'gi://Pango';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

import {SCENES, TOGGLE_SCRIPT, spawnDetached} from './utils.js';

export class TopBarController {
    constructor(onToggleTriptych) {
        this._onToggleTriptych = onToggleTriptych;
        this._wsButtons = [];
        this._wmSignals = [];
        this._displaySignals = [];
        this._winNotifyId = null;
        this._trackedWin = null;
    }

    enable(isLight) {
        // Left container: SECKRATES badge + [ 01 : DEV ] .. [ 06 : FFA ]
        this._leftBox = new St.BoxLayout({
            style_class: 'athenian-top-left',
            reactive: true,
            y_align: Clutter.ActorAlign.CENTER,
        });

        this._brandBtn = new St.Button({
            style_class: 'athenian-brand-btn',
            can_focus: true,
            y_align: Clutter.ActorAlign.CENTER,
        });
        const brandLabel = new St.Label({
            text: 'SECKRATES',
            y_align: Clutter.ActorAlign.CENTER,
        });
        brandLabel.clutter_text.ellipsize = Pango.EllipsizeMode.NONE;
        this._brandBtn.set_child(brandLabel);
        this._brandBtn.connect('clicked', () => this._onToggleTriptych());
        this._leftBox.add_child(this._brandBtn);

        this._wsBar = new St.BoxLayout({
            style_class: 'athenian-ws-bar',
            reactive: true,
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._wsScrollId = this._wsBar.connect('scroll-event', (_a, event) => {
            const wm = global.workspace_manager;
            const active = wm.get_active_workspace_index();
            const count = wm.n_workspaces;
            if (count <= 1)
                return Clutter.EVENT_PROPAGATE;
            const dir = event.get_scroll_direction();
            let target = active;
            if (dir === Clutter.ScrollDirection.UP)
                target = Math.max(0, active - 1);
            else if (dir === Clutter.ScrollDirection.DOWN)
                target = Math.min(count - 1, active + 1);
            else
                return Clutter.EVENT_PROPAGATE;
            if (target !== active)
                wm.get_workspace_by_index(target)?.activate(global.get_current_time());
            return Clutter.EVENT_STOP;
        });

        for (let i = 0; i < SCENES.length; i++) {
            const idx = i;
            const btn = new St.Button({
                style_class: 'athenian-ws-btn',
                label: `[ ${SCENES[i]} ]`,
                can_focus: true,
                y_align: Clutter.ActorAlign.CENTER,
            });
            btn.connect('button-press-event', (_a, event) => {
                const button = event.get_button();
                const ws = global.workspace_manager.get_workspace_by_index(idx);
                if (!ws)
                    return Clutter.EVENT_PROPAGATE;
                if (button === 3) {
                    const win = global.display.focus_window;
                    if (win && !win.is_on_all_workspaces())
                        win.change_workspace_by_index(idx, false);
                    ws.activate(global.get_current_time());
                    return Clutter.EVENT_STOP;
                }
                if (button === 1) {
                    ws.activate(global.get_current_time());
                    return Clutter.EVENT_STOP;
                }
                return Clutter.EVENT_PROPAGATE;
            });
            this._wsBar.add_child(btn);
            this._wsButtons.push(btn);
        }
        this._leftBox.add_child(this._wsBar);
        Main.panel._leftBox.insert_child_at_index(this._leftBox, 0);

        // Center: Active window title
        this._winTitle = new St.Label({
            style_class: 'athenian-win-title',
            text: '',
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._winTitle.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        this._winTitle.set_style('max-width: 220px;');
        Main.panel._centerBox.insert_child_at_index(this._winTitle, 0);

        // Right: Telemetry pill + Light/Dark toggle button
        this._rightBox = new St.BoxLayout({
            style_class: 'athenian-top-right',
            reactive: true,
            y_align: Clutter.ActorAlign.CENTER,
        });

        this._telemetryLabel = new St.Label({
            style_class: 'athenian-telemetry-pill',
            text: 'CPU --% · --',
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._telemetryLabel.clutter_text.ellipsize = Pango.EllipsizeMode.NONE;
        this._rightBox.add_child(this._telemetryLabel);

        this._themeBtn = new St.Button({
            style_class: 'athenian-theme-btn',
            can_focus: true,
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._themeLabel = new St.Label({
            text: isLight ? '☾ DARK' : '☀ LIGHT',
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._themeLabel.clutter_text.ellipsize = Pango.EllipsizeMode.NONE;
        this._themeBtn.set_child(this._themeLabel);
        this._themeBtn.connect('clicked', () => {
            spawnDetached([TOGGLE_SCRIPT, 'toggle']);
        });
        this._rightBox.add_child(this._themeBtn);

        Main.panel._rightBox.insert_child_at_index(this._rightBox, 0);

        const wm = global.workspace_manager;
        for (const sig of [
            'active-workspace-changed',
            'notify::n-workspaces',
            'workspace-added',
            'workspace-removed',
        ]) {
            this._wmSignals.push(wm.connect(sig, () => this._syncWorkspaces()));
        }

        const display = global.display;
        this._displaySignals.push(display.connect('window-created', () => this._syncWorkspaces()));
        this._displaySignals.push(display.connect('notify::focus-window', () => {
            this._syncWorkspaces();
            this._syncWindowTitle();
        }));

        this._syncWorkspaces();
        this._syncWindowTitle();
        this.setTheme(isLight);
    }

    setTheme(isLight) {
        if (this._themeLabel)
            this._themeLabel.text = isLight ? '☾ DARK' : '☀ LIGHT';
        for (const actor of [this._leftBox, this._winTitle, this._rightBox]) {
            if (!actor)
                continue;
            if (isLight)
                actor.add_style_class_name('light');
            else
                actor.remove_style_class_name('light');
        }
    }

    updateTelemetry(data) {
        if (!this._telemetryLabel)
            return;
        const cpu = data.sys?.cpu_pct ?? '--';
        const vram = data.gpu ? `${data.gpu.used_gb}G ${data.gpu.temp}°C` : '--';
        this._telemetryLabel.text = `CPU ${cpu}% · ${vram}`;
    }

    _syncWorkspaces() {
        const wm = global.workspace_manager;
        const activeIdx = wm.get_active_workspace_index();
        for (let i = 0; i < this._wsButtons.length; i++) {
            const btn = this._wsButtons[i];
            const ws = wm.get_workspace_by_index(i);
            const occupied = ws
                ? ws.list_windows().some(w => !w.is_skip_taskbar())
                : false;
            if (i === activeIdx)
                btn.add_style_class_name('active');
            else
                btn.remove_style_class_name('active');
            if (occupied)
                btn.add_style_class_name('occupied');
            else
                btn.remove_style_class_name('occupied');
        }
    }

    _syncWindowTitle() {
        if (this._trackedWin && this._winNotifyId) {
            try {
                this._trackedWin.disconnect(this._winNotifyId);
            } catch (_err) {
                // ignore stale window
            }
            this._winNotifyId = null;
            this._trackedWin = null;
        }
        const win = global.display.focus_window;
        if (!win) {
            if (this._winTitle)
                this._winTitle.text = '';
            return;
        }
        this._trackedWin = win;
        this._winNotifyId = win.connect('notify::title', () => {
            if (this._winTitle)
                this._winTitle.text = win.get_title() ?? '';
        });
        if (this._winTitle)
            this._winTitle.text = win.get_title() ?? '';
    }

    disable() {
        if (this._trackedWin && this._winNotifyId) {
            try {
                this._trackedWin.disconnect(this._winNotifyId);
            } catch (_err) {
                // ignore
            }
        }
        this._trackedWin = null;
        this._winNotifyId = null;

        const wm = global.workspace_manager;
        for (const id of this._wmSignals)
            wm.disconnect(id);
        this._wmSignals = [];

        const display = global.display;
        for (const id of this._displaySignals)
            display.disconnect(id);
        this._displaySignals = [];

        if (this._wsBar && this._wsScrollId) {
            this._wsBar.disconnect(this._wsScrollId);
            this._wsScrollId = null;
        }

        for (const actor of [this._leftBox, this._winTitle, this._rightBox]) {
            if (!actor)
                continue;
            actor.get_parent()?.remove_child(actor);
            actor.destroy();
        }
        this._leftBox = null;
        this._winTitle = null;
        this._rightBox = null;
        this._brandBtn = null;
        this._wsBar = null;
        this._wsButtons = [];
        this._telemetryLabel = null;
        this._themeLabel = null;
        this._themeBtn = null;
    }
}
