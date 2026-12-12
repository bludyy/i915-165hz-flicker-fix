import Clutter from 'gi://Clutter';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

// Slightly changes an invisible 1-pixel dot on every frame, so the screen
// never goes idle and the blink when resuming from idle never happens.
export default class KeepRedraw extends Extension {
    enable() {
        this._dot = new St.Widget({
            x: 0, y: 0, width: 1, height: 1,
            reactive: false,
            style: 'background-color: rgba(0,0,0,0.01);',
        });
        Main.layoutManager.uiGroup.add_child(this._dot);
        this._flip = false;
        this._timeline = new Clutter.Timeline({
            actor: this._dot, duration: 1000, repeat_count: -1,
        });
        this._timeline.connect('new-frame', () => {
            this._flip = !this._flip;
            this._dot.opacity = this._flip ? 255 : 254;
        });
        this._timeline.start();
    }


    disable() {
        this._timeline?.stop();
        this._timeline = null;
        this._dot?.destroy();
        this._dot = null;
    }
}
