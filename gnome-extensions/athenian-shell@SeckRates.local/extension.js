import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

import {PillarDock} from './pillarDock.js';
import {TopBarController} from './topBar.js';
import {TriptychOverlay} from './triptych.js';
import {SCRIPTS_DIR, TRIPTYCH_TRIGGER_PATH, runAsync, safeJson} from './utils.js';

export default class AthenianShellExtension extends Extension {
    enable() {
        this._interfaceSettings = new Gio.Settings({
            schema_id: 'org.gnome.desktop.interface',
        });
        this._isLight = this._interfaceSettings.get_string('color-scheme') === 'prefer-light';

        this._origOverviewToggle = Main.overview.toggle;
        this._triptych = new TriptychOverlay(() => {
            this._origOverviewToggle.call(Main.overview);
        });
        this._topBar = new TopBarController(() => this._triptych.toggle());
        this._dock = new PillarDock(() => this._triptych.toggle());

        this._triptych.enable(this._isLight);
        this._topBar.enable(this._isLight);
        this._dock.enable(this._isLight);

        Main.overview.toggle = () => {
            this._triptych.toggle();
        };

        this._schemeSigId = this._interfaceSettings.connect(
            'changed::color-scheme',
            () => {
                this._isLight = this._interfaceSettings.get_string('color-scheme') === 'prefer-light';
                this._topBar.setTheme(this._isLight);
                this._dock.setTheme(this._isLight);
                this._triptych.setTheme(this._isLight);
            }
        );

        // File monitor triggered by <Super>space custom keybinding
        try {
            const triggerFile = Gio.File.new_for_path(TRIPTYCH_TRIGGER_PATH);
            this._triggerMonitor = triggerFile.monitor_file(Gio.FileMonitorFlags.NONE, null);
            this._triggerSigId = this._triggerMonitor.connect('changed', (_m, _f, _o, ev) => {
                if (ev === Gio.FileMonitorEvent.CHANGED || ev === Gio.FileMonitorEvent.CREATED)
                    this._triptych.toggle();
            });
        } catch (err) {
            logError(err, 'athenian-shell: trigger monitor init failed');
        }

        this._polling = false;
        this._pollTelemetry();
        this._pollTimerId = GLib.timeout_add_seconds(
            GLib.PRIORITY_DEFAULT,
            4,
            () => {
                this._pollTelemetry();
                return GLib.SOURCE_CONTINUE;
            }
        );
    }

    async _pollTelemetry() {
        if (this._polling)
            return;
        this._polling = true;
        try {
            const [sysRaw, gpuRaw, dkrRaw, tunRaw] = await Promise.all([
                runAsync([`${SCRIPTS_DIR}/sys_stats.sh`]),
                runAsync([`${SCRIPTS_DIR}/gpu_vram.sh`]),
                runAsync([`${SCRIPTS_DIR}/docker_status.sh`]),
                runAsync([`${SCRIPTS_DIR}/tunnel_probe.sh`]),
            ]);
            const data = {
                sys: safeJson(sysRaw, null),
                gpu: safeJson(gpuRaw, null),
                docker: safeJson(dkrRaw, null),
                tunnel: safeJson(tunRaw, null),
            };
            this._topBar?.updateTelemetry(data);
            this._triptych?.updateTelemetry(data);
        } finally {
            this._polling = false;
        }
    }

    disable() {
        if (this._pollTimerId) {
            GLib.source_remove(this._pollTimerId);
            this._pollTimerId = null;
        }
        if (this._triggerMonitor) {
            if (this._triggerSigId)
                this._triggerMonitor.disconnect(this._triggerSigId);
            this._triggerMonitor.cancel();
            this._triggerMonitor = null;
            this._triggerSigId = null;
        }
        if (this._interfaceSettings && this._schemeSigId) {
            this._interfaceSettings.disconnect(this._schemeSigId);
            this._schemeSigId = null;
        }
        this._interfaceSettings = null;

        if (this._origOverviewToggle) {
            Main.overview.toggle = this._origOverviewToggle;
            this._origOverviewToggle = null;
        }

        this._dock?.disable();
        this._topBar?.disable();
        this._triptych?.disable();
        this._dock = null;
        this._topBar = null;
        this._triptych = null;
    }
}
