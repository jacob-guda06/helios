#!/usr/bin/env python3
"""Helios battery panel.

Opens below the Waybar battery icon. Shows battery details, a brightness
slider, and the power plans from tlp-pd. Escape or a click outside closes it.
"""

import json
import subprocess
from pathlib import Path

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, Gio, GLib, Gtk, GtkLayerShell  # noqa: E402

WIDTH = 420
MARGIN = 12  # Space kept between the panel and the screen edges
GAP = 10  # Space between the bar and the panel
MINIMUM_BRIGHTNESS = 5  # Never let the slider turn the screen black

# D-Bus service provided by tlp-pd (the same one as power-profiles-daemon).
POWER_NAME = "org.freedesktop.UPower.PowerProfiles"
POWER_PATH = "/org/freedesktop/UPower/PowerProfiles"

# Power plans: D-Bus name, icon, and label.
PLANS = [
    ("power-saver", "\U000f032a", "Saver"),
    ("balanced", "\U000f05d1", "Balanced"),
    ("performance", "\U000f04c5", "Performance"),
]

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
button label { font-size: 10pt; }
"""


# ---------- System information ----------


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


def battery_details():
    """Describe the charge, remaining time, and health of the battery."""
    battery = next(Path("/sys/class/power_supply").glob("BAT*"), None)
    if battery is None:
        return "No battery found"

    def value(name):
        try:
            return (battery / name).read_text().strip()
        except OSError:
            return "0"

    # Some batteries report energy (energy_*) and others charge (charge_*).
    kind, rate_name = "energy", "power_now"
    if not (battery / "energy_now").exists():
        kind, rate_name = "charge", "current_now"
    now, full, design = (
        int(value(f"{kind}_{name}")) for name in ("now", "full", "full_design")
    )
    rate = abs(int(value(rate_name)))
    status = value("status")

    text = f"{value('capacity')}%  {status}"
    if rate and status in ("Charging", "Discharging"):
        hours = (now if status == "Discharging" else full - now) / rate
        ending = "left" if status == "Discharging" else "until full"
        text += f", {int(hours)}h {int(hours % 1 * 60):02d}m {ending}"
    if design:
        text += f"\nBattery health {full / design:.0%}"
    return text


def get_brightness():
    """Return the screen brightness as a percentage."""
    fields = run("brightnessctl", "-m", "-c", "backlight").split(",")
    return int(fields[3].rstrip("%")) if len(fields) > 3 else 100


def power_call(method, signature, *arguments):
    """Call the power plan service and return its unpacked reply."""
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
    reply = bus.call_sync(
        POWER_NAME,
        POWER_PATH,
        "org.freedesktop.DBus.Properties",
        method,
        GLib.Variant(signature, (POWER_NAME, *arguments)),
        None,
        Gio.DBusCallFlags.NONE,
        5000,
    )
    return reply.unpack()


def get_plan():
    """Return the active power plan, or None if tlp-pd is not running."""
    try:
        return power_call("Get", "(ss)", "ActiveProfile")[0]
    except GLib.Error:
        return None


# ---------- Panel ----------


class BatteryPanel(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="helios.BatteryPanel")
        self.window = None
        self.pending_brightness = None

    def do_activate(self):
        # Clicking the battery icon again closes the open panel.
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
        GtkLayerShell.set_namespace(self.window, "helios-battery")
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
        shield.add(self.build_panel())
        self.window.add(shield)

        self.window.connect("button-press-event", lambda *_: self.quit())
        self.window.connect("key-press-event", self.on_key)
        self.window.show_all()

    def build_panel(self):
        panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        panel.get_style_context().add_class("panel")
        panel.set_size_request(WIDTH, -1)

        # Battery details, refreshed while the panel is open
        details = self.label(battery_details(), "details")
        panel.add(details)
        GLib.timeout_add_seconds(
            5, lambda: details.set_text(battery_details()) or True
        )

        # Brightness slider
        brightness = max(MINIMUM_BRIGHTNESS, get_brightness())
        self.brightness_label = self.label("", "heading")
        self.show_brightness(brightness)
        slider = Gtk.Scale.new_with_range(
            Gtk.Orientation.HORIZONTAL, MINIMUM_BRIGHTNESS, 100, 5
        )
        slider.set_draw_value(False)
        slider.set_value(brightness)
        slider.connect("value-changed", self.on_brightness)
        panel.add(self.brightness_label)
        panel.add(slider)

        # Power plans
        panel.add(self.label("\U000f0425  Power plan", "heading"))
        self.plan_buttons = {}
        self.plan_note = self.label("", "note")
        row = Gtk.Box(spacing=6, homogeneous=True)
        for plan, icon, name in PLANS:
            button = Gtk.Button(label=f"{icon} {name}")
            button.connect("clicked", self.on_plan, plan)
            self.plan_buttons[plan] = button
            row.add(button)
        panel.add(row)
        panel.add(self.plan_note)
        self.show_plan()
        return panel

    @staticmethod
    def label(text, style):
        label = Gtk.Label(label=text, xalign=0, wrap=True, max_width_chars=40)
        label.get_style_context().add_class(style)
        return label

    # ---------- Brightness ----------

    def show_brightness(self, value):
        self.brightness_label.set_text(f"\U000f00e0  Brightness {value}%")

    def on_brightness(self, slider):
        """Update the label now and the screen at most every 50 ms."""
        value = round(slider.get_value())
        self.show_brightness(value)
        if self.pending_brightness is None:
            GLib.timeout_add(50, self.apply_brightness)
        self.pending_brightness = value

    def apply_brightness(self):
        run("brightnessctl", "-q", "-c", "backlight", "set", f"{self.pending_brightness}%")
        self.pending_brightness = None
        return False

    # ---------- Power plans ----------

    def show_plan(self, error=""):
        """Highlight the active plan, or explain why there is none."""
        active = get_plan()
        if active is None:
            error = "Power plans need tlp-pd to be installed and running."

        for plan, button in self.plan_buttons.items():
            button.set_sensitive(active is not None)
            style = button.get_style_context()
            if plan == active:
                style.add_class("active")
            else:
                style.remove_class("active")

        self.plan_note.set_text(error)
        self.plan_note.set_no_show_all(not error)
        self.plan_note.set_visible(bool(error))

    def on_plan(self, _button, plan):
        try:
            power_call(
                "Set", "(ssv)", "ActiveProfile", GLib.Variant("s", plan)
            )
            self.show_plan()
        except GLib.Error as error:
            self.show_plan(f"Could not change the plan: {error.message}")

    # ---------- Closing ----------

    def on_key(self, _window, event):
        if event.keyval == Gdk.KEY_Escape:
            self.quit()
            return True
        return False

    def do_shutdown(self):
        # Apply a last slider movement that is still waiting.
        if self.pending_brightness is not None:
            self.apply_brightness()
        Gtk.Application.do_shutdown(self)


if __name__ == "__main__":
    BatteryPanel().run()
