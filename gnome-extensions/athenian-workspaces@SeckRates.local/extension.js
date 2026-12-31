import Clutter from 'gi://Clutter';
import St from 'gi://St';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const SCENES = [
    '01 : DEV',
    '02 : SEO',
    '03 : LAB',
    '04 : GFX',
    '05 : PLAY',
    '06 : FFA',
];

export default class AthenianWorkspacesExtension extends Extension {
    enable() {
        this._buttons = [];
        this._wmSignals = [];
        this._displaySignals = [];
        this._box = new St.BoxLayout({
            style_class: 'athenian-ws-bar',
            reactive: true,
            y_align: Clutter.ActorAlign.CENTER,
        });

        this._scrollId = this._box.connect('scroll-event', (_actor, event) => {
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

            if (target !== active) {
                const ws = wm.get_workspace_by_index(target);
                ws?.activate(global.get_current_time());
            }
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
            btn.connect('button-press-event', (_actor, event) => {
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
            this._box.add_child(btn);
            this._buttons.push(btn);
        }

        Main.panel._centerBox.insert_child_at_index(this._box, 0);

        const wm = global.workspace_manager;
        for (const sig of [
            'active-workspace-changed',
            'notify::n-workspaces',
            'workspace-added',
            'workspace-removed',
        ]) {
            this._wmSignals.push(wm.connect(sig, () => this._sync()));
        }

        const display = global.display;
        for (const sig of ['window-created', 'notify::focus-window'])
            this._displaySignals.push(display.connect(sig, () => this._sync()));

        this._sync();
    }

    _sync() {
        if (!this._buttons)
            return;
        const wm = global.workspace_manager;
        const activeIdx = wm.get_active_workspace_index();

        for (let i = 0; i < this._buttons.length; i++) {
            const btn = this._buttons[i];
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

    disable() {
        const wm = global.workspace_manager;
        for (const id of this._wmSignals ?? [])
            wm.disconnect(id);
        this._wmSignals = [];

        const display = global.display;
        for (const id of this._displaySignals ?? [])
            display.disconnect(id);
        this._displaySignals = [];

        if (this._box) {
            if (this._scrollId) {
                this._box.disconnect(this._scrollId);
                this._scrollId = null;
            }
            const parent = this._box.get_parent();
            parent?.remove_child(this._box);
            this._box.destroy();
            this._box = null;
        }
        this._buttons = [];
    }
}
