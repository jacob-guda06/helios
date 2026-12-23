"""Shared by the Helios bar panels; meant to be imported, not run.

Provides the window below the bar, its theme, and a slider. Needs
python-gobject and gtk-layer-shell.
"""

import json
import subprocess

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell, Pango  # noqa: E402

WIDTH = 420
MARGIN = 12  # Space kept between the panel and the screen edges
GAP = 10  # Space between the bar and the panel

# Gruvbox Dark palette with amber accents, matching Rofi and Waybar.
STYLE = b"""
@define-color bg      #282828;
@define-color bg_alt  #3c3836;
@define-color fg      #ebdbb2;
@define-color muted   #a89984;
@define-color accent  #E0AF68;

* { font-family: "JetBrainsMono Nerd Font"; font-size: 12pt; }
window { background: transparent; }

.panel {
    background: @bg;
    color: @fg;
    border: 2px solid @accent;
    border-radius: 8px;
    padding: 16px;
}

.details { background: @bg_alt; border-radius: 8px; padding: 10px; }
.heading { color: @accent; }
.note { color: @muted; font-size: 10pt; }

scale { padding: 6px 0; }
scale trough {
    background: @bg_alt;
    border: none;
    border-radius: 5px;
    min-height: 10px;
}
scale highlight { background: @accent; border: none; border-radius: 5px; }
scale slider {
    background: @fg;
    border: none;
    border-radius: 9px;
    box-shadow: none;
    min-width: 18px;
    min-height: 18px;
    margin: -4px 0;
}

button {
    background: @bg_alt;
    color: @fg;
    border: none;
    border-radius: 5px;
    box-shadow: none;
    text-shadow: none;
    padding: 8px 4px;
}
button:hover { background: #504945; }
button.active { background: @accent; color: @bg; }
button.icon { padding: 4px 12px; }
button label { font-size: 10pt; }
"""


# ---------- Helpers ----------


def run(*command):
    """Return the output of a command, or an empty string if it fails."""
    try:
        return subprocess.run(command, capture_output=True, text=True).stdout
    except OSError:
        return ""


def panel_position():
    """Return the panel's left and top offsets on the focused monitor."""
    pointer = json.loads(run("hyprctl", "-j", "cursorpos"))["x"]
    monitors = json.loads(run("hyprctl", "-j", "monitors"))
    monitor = next(m for m in monitors if m["focused"])

    screen_width = int(monitor["width"] / monitor["scale"])
    left = int(pointer - monitor["x"] - WIDTH / 2)
    left = max(MARGIN, min(left, screen_width - WIDTH - MARGIN))
    bar_height = monitor["reserved"][1]
    return left, bar_height + GAP


def make_label(text, style):
    """Return a left-aligned label that uses a style from the theme."""
    label = Gtk.Label(label=text, xalign=0, wrap=True, max_width_chars=40)
    label.get_style_context().add_class(style)
    return label


def make_button(text, on_click, *arguments):
    """Return a button that shortens text that is too long for it."""
    label = Gtk.Label(label=text, ellipsize=Pango.EllipsizeMode.END)
    button = Gtk.Button()
    button.add(label)
    button.connect("clicked", lambda _button: on_click(*arguments))
    return button


def set_active(button, active):
    """Highlight a button, or return it to its normal color."""
    style = button.get_style_context()
    if active:
        style.add_class("active")
    else:
        style.remove_class("active")


# ---------- Slider ----------


class Slider(Gtk.Scale):
    """A percentage slider.

    While it is dragged, on_move runs for every step, and on_apply at most
    every 50 ms because it starts a program.
    """

    def __init__(self, minimum, value, on_move, on_apply):
        super().__init__(
            adjustment=Gtk.Adjustment(
                value=value,
                lower=minimum,
                upper=100,
                step_increment=5,
                page_increment=5,
            ),
            draw_value=False,
            hexpand=True,
        )
        self.on_move = on_move
        self.on_apply = on_apply
        self.pending = None
        self.handler = self.connect("value-changed", self.on_changed)

    def on_changed(self, _slider):
        value = round(self.get_value())
        if self.pending is None:
            GLib.timeout_add(50, self.apply)
        self.pending = value
        self.on_move(value)

    def apply(self):
        """Apply the latest value, if one is still waiting."""
        if self.pending is not None:
            value, self.pending = self.pending, None
            self.on_apply(value)
        return False

    def show_value(self, value):
        """Move the slider without applying the value."""
        if self.pending is None:
            with self.handler_block(self.handler):
                self.set_value(value)


# ---------- Panel ----------


class Panel(Gtk.Application):
    """A panel below the bar, centered on the mouse pointer.

    Subclasses add their widgets in build(). Escape, a click outside, or
    starting the same panel again closes it.
    """

    def __init__(self, name):
        super().__init__(application_id=f"helios.{name.capitalize()}Panel")
        self.name = name
        self.window = None
        self.sliders = []

    def build(self, box):
        """Add the panel's widgets to a vertical box."""
        raise NotImplementedError

    def add_slider(self, box, *arguments):
        """Add a slider whose last movement is applied when the panel closes."""
        slider = Slider(*arguments)
        self.sliders.append(slider)
        box.add(slider)
        return slider

    def do_activate(self):
        # Clicking the bar icon again closes the open panel.
        if self.window:
            self.quit()
            return

        provider = Gtk.CssProvider()
        provider.load_from_data(STYLE)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_USER
        )
        self.build_window()

    def build_window(self):
        """Create a transparent full-screen window that holds the panel."""
        self.window = Gtk.ApplicationWindow(application=self)
        self.window.set_visual(self.window.get_screen().get_rgba_visual())

        GtkLayerShell.init_for_window(self.window)
        GtkLayerShell.set_namespace(self.window, f"helios-{self.name}")
        GtkLayerShell.set_layer(self.window, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_exclusive_zone(self.window, -1)
        GtkLayerShell.set_keyboard_mode(
            self.window, GtkLayerShell.KeyboardMode.EXCLUSIVE
        )
        for edge in ("TOP", "BOTTOM", "LEFT", "RIGHT"):
            GtkLayerShell.set_anchor(
                self.window, getattr(GtkLayerShell.Edge, edge), True
            )

        # An event box stops clicks on the panel from reaching the window.
        left, top = panel_position()
        shield = Gtk.EventBox(halign=Gtk.Align.START, valign=Gtk.Align.START)
        shield.set_margin_start(left)
        shield.set_margin_top(top)
        shield.connect("button-press-event", lambda *_: True)

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        box.get_style_context().add_class("panel")
        box.set_size_request(WIDTH, -1)
        self.build(box)
        shield.add(box)
        self.window.add(shield)

        self.window.connect("button-press-event", lambda *_: self.quit())
        self.window.connect("key-press-event", self.on_key)
        self.window.show_all()

    def on_key(self, _window, event):
        if event.keyval == Gdk.KEY_Escape:
            self.quit()
            return True
        return False

    def do_shutdown(self):
        for slider in self.sliders:
            slider.apply()
        Gtk.Application.do_shutdown(self)
