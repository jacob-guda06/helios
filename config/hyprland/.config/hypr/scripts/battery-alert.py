#!/usr/bin/env python3
"""Helios low battery alerts.

Started with the Hyprland session. Waits for battery changes from UPower and
shows a notification at each level below. Plugging in the charger clears it.
"""

from gi.repository import Gio, GLib

# Alert levels, highest first: percentage, urgency, title, and message.
# Critical alerts stay on screen until dismissed (see the Mako configuration).
NORMAL, CRITICAL = 1, 2
LEVELS = [
    (20, NORMAL, "Battery low", "Plug in the charger soon."),
    (10, CRITICAL, "Battery very low", "Plug in the charger now."),
    # UPower turns the laptop off at 2% (PercentageAction in UPower.conf).
    (5, CRITICAL, "Battery almost empty", "Save your work. Shutdown is at 2%."),
]
NORMAL_TIMEOUT = 10000  # In milliseconds

DISCHARGING = 2  # Battery state number used by UPower


class BatteryAlert:
    def __init__(self):
        self.last_level = None  # Lowest level already shown on this discharge
        self.notification = 0  # ID of the current notification, 0 if none
        self.battery = Gio.DBusProxy.new_for_bus_sync(
            Gio.BusType.SYSTEM,
            Gio.DBusProxyFlags.NONE,
            None,
            "org.freedesktop.UPower",
            "/org/freedesktop/UPower/devices/DisplayDevice",
            "org.freedesktop.UPower.Device",
            None,
        )
        self.battery.connect("g-properties-changed", lambda *_: self.check())
        self.check()

    def value(self, name):
        variant = self.battery.get_cached_property(name)
        return variant.unpack() if variant else 0

    def check(self):
        """Show an alert if the battery has dropped to a new level."""
        if self.value("State") != DISCHARGING:
            self.clear()
            return

        percentage = self.value("Percentage")
        reached = [level for level in LEVELS if percentage <= level[0]]
        if not reached:
            return
        level = reached[-1]
        if self.last_level is None or level[0] < self.last_level:
            self.last_level = level[0]
            self.show(percentage, *level[1:])

    def show(self, percentage, urgency, title, message):
        reply = self.notify_call(
            "Notify",
            GLib.Variant(
                "(susssasa{sv}i)",
                (
                    "Battery",
                    self.notification,  # Replaces the previous alert
                    "",
                    f"\U000f0083  {title}: {percentage:.0f}%",
                    message,
                    [],
                    {"urgency": GLib.Variant("y", urgency)},
                    0 if urgency == CRITICAL else NORMAL_TIMEOUT,
                ),
            ),
        )
        self.notification = reply[0] if reply else 0

    def clear(self):
        """Close the alert and start over for the next discharge."""
        if self.notification:
            self.notify_call(
                "CloseNotification", GLib.Variant("(u)", (self.notification,))
            )
        self.notification = 0
        self.last_level = None

    def notify_call(self, method, parameters):
        """Call the notification service and return its unpacked reply."""
        try:
            reply = Gio.bus_get_sync(Gio.BusType.SESSION).call_sync(
                "org.freedesktop.Notifications",
                "/org/freedesktop/Notifications",
                "org.freedesktop.Notifications",
                method,
                parameters,
                None,
                Gio.DBusCallFlags.NONE,
                5000,
            )
            return reply.unpack()
        except GLib.Error as error:
            print(f"Notification failed: {error.message}")
            return None


if __name__ == "__main__":
    alert = BatteryAlert()
    GLib.MainLoop().run()
