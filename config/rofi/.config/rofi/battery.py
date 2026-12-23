#!/usr/bin/env python3
"""Helios battery panel.

Opens below the Waybar battery icon. Shows battery details, a brightness
slider, and the power plans from tlp-pd.
"""

from pathlib import Path

from panel import Panel, make_button, make_label, run, set_active
from gi.repository import Gio, GLib, Gtk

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


# ---------- System information ----------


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


class BatteryPanel(Panel):
    def build(self, box):
        # Battery details, refreshed while the panel is open
        details = make_label(battery_details(), "details")
        box.add(details)
        GLib.timeout_add_seconds(
            5, lambda: details.set_text(battery_details()) or True
        )

        # Brightness slider
        brightness = max(MINIMUM_BRIGHTNESS, get_brightness())
        self.brightness_label = make_label("", "heading")
        self.show_brightness(brightness)
        box.add(self.brightness_label)
        self.add_slider(
            box,
            MINIMUM_BRIGHTNESS,
            brightness,
            self.show_brightness,
            self.set_brightness,
        )

        # Power plans
        box.add(make_label("\U000f0425  Power plan", "heading"))
        self.plan_buttons = {}
        self.plan_note = make_label("", "note")
        row = Gtk.Box(spacing=6, homogeneous=True)
        for plan, icon, name in PLANS:
            button = make_button(f"{icon} {name}", self.set_plan, plan)
            self.plan_buttons[plan] = button
            row.add(button)
        box.add(row)
        box.add(self.plan_note)
        self.show_plan()

    def show_brightness(self, value):
        self.brightness_label.set_text(f"\U000f00e0  Brightness {value}%")

    def set_brightness(self, value):
        run("brightnessctl", "-q", "-c", "backlight", "set", f"{value}%")

    def show_plan(self, error=""):
        """Highlight the active plan, or explain why there is none."""
        active = get_plan()
        if active is None:
            error = "Power plans need tlp-pd to be installed and running."

        for plan, button in self.plan_buttons.items():
            button.set_sensitive(active is not None)
            set_active(button, plan == active)

        self.plan_note.set_text(error)
        self.plan_note.set_no_show_all(not error)
        self.plan_note.set_visible(bool(error))

    def set_plan(self, plan):
        try:
            power_call(
                "Set", "(ssv)", "ActiveProfile", GLib.Variant("s", plan)
            )
            self.show_plan()
        except GLib.Error as error:
            self.show_plan(f"Could not change the plan: {error.message}")


if __name__ == "__main__":
    BatteryPanel("battery").run()
