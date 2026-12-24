#!/usr/bin/env python3
"""Helios battery panel.

Opens below the Waybar battery icon. Shows battery details, a brightness
slider, a night light button, a charge limit switch, and the power plans
from tlp-pd.
"""

import shutil
import subprocess
from pathlib import Path

from panel import Panel, make_button, make_label, run, set_active
from gi.repository import Gio, GLib, Gtk

MINIMUM_BRIGHTNESS = 5  # Never let the slider turn the screen black
NIGHT_LIGHT_WARMTH = 4000  # In kelvin; lower is warmer, 6000 is neutral

# D-Bus service provided by tlp-pd (the same one as power-profiles-daemon).
POWER_NAME = "org.freedesktop.UPower.PowerProfiles"
POWER_PATH = "/org/freedesktop/UPower/PowerProfiles"

# D-Bus interface of a battery in UPower, which controls the charge limit.
UPOWER_DEVICE = "org.freedesktop.UPower.Device"

# Power plans: D-Bus name, icon, and label.
PLANS = [
    ("power-saver", "\U000f032a", "Saver"),
    ("balanced", "\U000f05d1", "Balanced"),
    ("performance", "\U000f04c5", "Performance"),
]


# ---------- System information ----------


def find_battery():
    """Return the battery's system folder, or None if there is none."""
    return next(Path("/sys/class/power_supply").glob("BAT*"), None)


def battery_details():
    """Describe the charge, remaining time, and health of the battery."""
    battery = find_battery()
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


def night_light_on():
    """Return whether the night light is on; it runs only while in use."""
    return bool(run("pgrep", "-x", "hyprsunset"))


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


def battery_call(interface, method, parameters):
    """Call UPower's battery object and return its unpacked reply."""
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
    reply = bus.call_sync(
        "org.freedesktop.UPower",
        f"/org/freedesktop/UPower/devices/battery_{find_battery().name}",
        interface,
        method,
        parameters,
        None,
        Gio.DBusCallFlags.NONE,
        5000,
    )
    return reply.unpack()


def get_charge_limit():
    """Return whether the charge limit is on, or None if unsupported."""
    if find_battery() is None:
        return None
    try:
        values = battery_call(
            "org.freedesktop.DBus.Properties",
            "GetAll",
            GLib.Variant("(s)", (UPOWER_DEVICE,)),
        )[0]
    except GLib.Error:
        return None
    if not values.get("ChargeThresholdSupported"):
        return None
    return values["ChargeThresholdEnabled"]


# ---------- Panel ----------


class BatteryPanel(Panel):
    def build(self, box):
        # Battery details, refreshed while the panel is open
        details = make_label(battery_details(), "details")
        box.add(details)
        GLib.timeout_add_seconds(
            5, lambda: details.set_text(battery_details()) or True
        )

        # Charge limit, which stops charging early to slow battery wear
        self.limit_button = make_button("", self.toggle_charge_limit)
        self.limit_button.get_style_context().add_class("icon")
        limit_label = make_label("\U000f12a3  Charge limit", "heading")
        limit_label.set_hexpand(True)
        row = Gtk.Box(spacing=6)
        row.add(limit_label)
        row.add(self.limit_button)
        box.add(row)
        self.show_charge_limit()

        # Brightness slider, with the night light button beside its heading
        brightness = max(MINIMUM_BRIGHTNESS, get_brightness())
        self.brightness_label = make_label("", "heading")
        self.brightness_label.set_hexpand(True)
        self.show_brightness(brightness)
        self.night_button = make_button(
            "\U000f0594 Night light", self.toggle_night_light
        )
        self.night_button.get_style_context().add_class("icon")
        self.night_button.set_sensitive(shutil.which("hyprsunset") is not None)
        set_active(self.night_button, night_light_on())
        row = Gtk.Box(spacing=6)
        row.add(self.brightness_label)
        row.add(self.night_button)
        box.add(row)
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

    def show_charge_limit(self):
        limit = get_charge_limit()
        text = {True: "On", False: "Off", None: "Not supported"}[limit]
        self.limit_button.get_child().set_text(text)
        self.limit_button.set_sensitive(limit is not None)
        set_active(self.limit_button, bool(limit))

    def toggle_charge_limit(self):
        """Switch the limit; UPower remembers it after a reboot."""
        try:
            battery_call(
                UPOWER_DEVICE,
                "EnableChargeThreshold",
                GLib.Variant("(b)", (not get_charge_limit(),)),
            )
        except GLib.Error as error:
            print(f"Could not change the charge limit: {error.message}")
        self.show_charge_limit()

    def show_brightness(self, value):
        self.brightness_label.set_text(f"\U000f00e0  Brightness {value}%")

    def set_brightness(self, value):
        run("brightnessctl", "-q", "-c", "backlight", "set", f"{value}%")

    def toggle_night_light(self):
        """Start or stop hyprsunset, which keeps running after the panel."""
        turn_on = not night_light_on()
        if turn_on:
            subprocess.Popen(
                ["hyprsunset", "--temperature", str(NIGHT_LIGHT_WARMTH)],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
            )
        else:
            run("pkill", "-x", "hyprsunset")
        set_active(self.night_button, turn_on)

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
