#!/usr/bin/env python3
"""Helios sound panel.

Opens below the Waybar volume icon. Has volume and microphone sliders with
mute buttons, a list of output devices, and a button for the full mixer.
"""

import json
import subprocess

from panel import Panel, make_button, make_label, run, set_active
from gi.repository import GLib, Gtk

# Controls: name, wpctl device, icon, and muted icon.
CONTROLS = [
    ("Volume", "@DEFAULT_AUDIO_SINK@", "\U000f057e", "\U000f0581"),
    ("Microphone", "@DEFAULT_AUDIO_SOURCE@", "\U000f036c", "\U000f036d"),
]


# ---------- System information ----------


def get_volume(device):
    """Return a device's volume percentage and whether it is muted."""
    # wpctl prints "Volume: 0.55" or "Volume: 0.55 [MUTED]".
    fields = run("wpctl", "get-volume", device).split()
    if len(fields) < 2:
        return 0, False
    return round(float(fields[1]) * 100), "[MUTED]" in fields


def get_outputs():
    """Return the name and description of each output device."""
    try:
        sinks = json.loads(run("pactl", "-f", "json", "list", "sinks"))
    except ValueError:
        return []
    return [(sink["name"], sink["description"]) for sink in sinks]


# ---------- Panel ----------


class VolumeControl:
    """A heading, mute button, and slider for one device."""

    def __init__(self, panel, box, name, device, icon, muted_icon):
        self.name = name
        self.device = device
        self.icons = (icon, muted_icon)
        self.muted = False

        self.label = make_label("", "heading")
        self.label.set_hexpand(True)
        self.mute_button = make_button("", self.toggle_mute)
        self.mute_button.get_style_context().add_class("icon")
        row = Gtk.Box(spacing=6)
        row.add(self.label)
        row.add(self.mute_button)
        box.add(row)
        self.slider = panel.add_slider(
            box, 0, 0, self.show_volume, self.set_volume
        )
        self.refresh()

    def refresh(self):
        """Show the current volume, which other programs can change too."""
        if self.slider.pending is None:
            volume, self.muted = get_volume(self.device)
            self.slider.show_value(volume)
            self.show_volume(volume)

    def show_volume(self, volume):
        state = " (muted)" if self.muted else ""
        self.label.set_text(f"{self.icons[self.muted]}  {self.name} {volume}%{state}")
        self.mute_button.get_child().set_text("Unmute" if self.muted else "Mute")
        set_active(self.mute_button, self.muted)

    def set_volume(self, volume):
        run("wpctl", "set-volume", self.device, f"{volume}%")

    def toggle_mute(self):
        run("wpctl", "set-mute", self.device, "toggle")
        self.refresh()


class VolumePanel(Panel):
    def build(self, box):
        # Volume and microphone sliders
        self.controls = [
            VolumeControl(self, box, *control) for control in CONTROLS
        ]

        # Output devices, with the current one highlighted
        box.add(make_label("\U000f04c3  Output", "heading"))
        self.output_box = Gtk.Box(
            orientation=Gtk.Orientation.VERTICAL, spacing=6
        )
        box.add(self.output_box)
        self.outputs = None
        self.output_buttons = {}
        self.refresh_outputs()

        box.add(make_button("\U000f0493  Open mixer", self.open_mixer))
        GLib.timeout_add_seconds(1, self.refresh)

    def refresh(self):
        for control in self.controls:
            control.refresh()
        self.refresh_outputs()
        return True

    def refresh_outputs(self):
        """Rebuild the device list if it changed, and mark the current one."""
        outputs = get_outputs()
        if outputs != self.outputs:
            self.outputs = outputs
            self.output_buttons = {}
            for child in self.output_box.get_children():
                child.destroy()
            for name, description in outputs:
                button = make_button(description, self.set_output, name)
                self.output_buttons[name] = button
                self.output_box.add(button)
            self.output_box.show_all()

        current = run("pactl", "get-default-sink").strip()
        for name, button in self.output_buttons.items():
            set_active(button, name == current)

    def set_output(self, name):
        run("pactl", "set-default-sink", name)
        self.refresh()

    def open_mixer(self):
        subprocess.Popen(["pavucontrol"], start_new_session=True)
        self.quit()


if __name__ == "__main__":
    VolumePanel("volume").run()
