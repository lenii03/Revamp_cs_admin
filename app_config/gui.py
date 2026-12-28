#!/usr/bin/env python3
"""
CS Admin Brand Manager & Windows Release Studio GUI
Built with the Python standard library (tkinter). Zero external dependencies.
"""

import json
import os
import queue
import re
import shutil
import subprocess
import sys
import threading
import tkinter as tk
import zlib
from tkinter import colorchooser, filedialog, messagebox, ttk

from brand_config_io import (
    BRAND_DEFAULTS,
    HEX_COLOR_RE,
    contrast_on_hex,
    generate_inno_guid,
    normalize_hex_color,
    parse_brand_config_file,
    save_brand_config_file,
    validate_brand_config,
)

WORKSPACE_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRANDS_DIR = os.path.join(WORKSPACE_ROOT, "app_config", "brands")
CONFIGS_DIR = os.path.join(WORKSPACE_ROOT, "lib", "app_config", "configs")
CURRENT_BRAND_FILE = os.path.join(WORKSPACE_ROOT, ".current_brand")
DART_CLI = os.path.join(WORKSPACE_ROOT, "app_config", "app_config.dart")
DEFAULT_BRAND = "rendezvous"

IS_WIN = sys.platform.startswith("win")
UI_FONT = "Segoe UI" if IS_WIN else "Helvetica"
MONO_FONT = "Consolas" if IS_WIN else "Monospace"

C = {
    "bg": "#f8fafc",
    "sidebar": "#ffffff",
    "surface": "#f1f5f9",
    "card": "#ffffff",
    "card_hover": "#f1f5f9",
    "selected": "#ecfeff",
    "border": "#e2e8f0",
    "border_strong": "#cbd5e1",
    "text": "#0f172a",
    "muted": "#475569",
    "subtle": "#64748b",
    "accent": "#0891b2",
    "accent_hover": "#0e7490",
    "accent_soft": "#cffafe",
    "success": "#15803d",
    "success_bg": "#dcfce7",
    "info": "#1d4ed8",
    "info_bg": "#dbeafe",
    "warning": "#b45309",
    "warning_bg": "#fef3c7",
    "danger": "#dc2626",
    "danger_bg": "#fee2e2",
    "console_bg": "#ffffff",
}

AVATAR_COLORS = [
    "#06b6d4",
    "#10b981",
    "#6366f1",
    "#f59e0b",
    "#ec4899",
    "#38bdf8",
]


def F(size, weight="normal", family=None):
    return (family or UI_FONT, size, weight)


def resolve_dart_bin():
    """Locate dart executable/batch script on Windows (including FVM)."""
    candidates = [
        os.path.join(WORKSPACE_ROOT, ".fvm", "flutter_sdk", "bin", "dart.bat"),
        os.path.join(WORKSPACE_ROOT, ".fvm", "flutter_sdk", "bin", "dart.exe"),
        os.path.join(WORKSPACE_ROOT, ".fvm", "flutter_sdk", "bin", "dart"),
    ]
    for path in candidates:
        if os.path.isfile(path):
            return path
    return shutil.which("dart") or shutil.which("dart.bat") or "dart"


def make_avatar(parent, text, size, bg):
    color = AVATAR_COLORS[zlib.crc32(text.encode("utf-8")) % len(AVATAR_COLORS)]
    canvas = tk.Canvas(
        parent, width=size, height=size, bg=bg, highlightthickness=0, bd=0
    )
    r = max(6, size // 4)
    pts = [
        r, 0, size - r, 0, size, 0, size, r,
        size, size - r, size, size, size - r, size, r, size,
        0, size, 0, size - r, 0, r, 0, 0,
    ]
    canvas.create_polygon(pts, smooth=True, fill=color, outline=color)
    initials = (
        "".join(part[0] for part in text.replace("_", " ").split()[:2]).upper()
        or "?"
    )
    canvas.create_text(
        size / 2,
        size / 2,
        text=initials,
        fill="#ffffff",
        font=F(max(9, int(size / 3.2)), "bold"),
    )
    return canvas


def load_brand_icon(path, target_size):
    try:
        orig = tk.PhotoImage(file=path)
        w, h = orig.width(), orig.height()
        step = max(1, round(max(w, h) / target_size))
        return orig.subsample(step, step) if step > 1 else orig
    except Exception:
        return None


def parse_brand_dart(brand_id):
    path = os.path.join(CONFIGS_DIR, f"{brand_id}_config.dart")
    return parse_brand_config_file(path, brand_id)


def load_releases(brand_id):
    path = os.path.join(BRANDS_DIR, brand_id, "releases.json")
    if not os.path.exists(path):
        return {"brandId": brand_id, "maxAppcastItems": 10, "releases": []}
    try:
        with open(path, "r", encoding="utf-8") as fh:
            return json.load(fh)
    except Exception:
        return {"brandId": brand_id, "maxAppcastItems": 10, "releases": []}


def parse_version_tuple(raw):
    m = re.match(r"^(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$", (raw or "").strip())
    if not m:
        return (1, 0, 0, 1)
    return (
        int(m.group(1)),
        int(m.group(2)),
        int(m.group(3)),
        int(m.group(4)) if m.group(4) else 1,
    )


def bump_version(current_ver, bump_type):
    maj, min_, pat, bld = parse_version_tuple(current_ver)
    if bump_type == "none":
        return f"{maj}.{min_}.{pat}+{bld}"
    if bump_type == "revision":
        return f"{maj}.{min_}.{pat}+{bld + 1}"
    if bump_type == "patch":
        return f"{maj}.{min_}.{pat + 1}+{bld + 1}"
    if bump_type == "minor":
        return f"{maj}.{min_ + 1}.0+{bld + 1}"
    if bump_type == "major":
        return f"{maj + 1}.0.0+{bld + 1}"
    return current_ver


class FlatButton(tk.Label):
    def __init__(self, parent, text, command=None, kind="secondary", padx=14, pady=7):
        self._command = command
        self._enabled = True
        self._kind = kind
        colors = {
            "primary": (C["accent"], C["accent_hover"], "#ffffff"),
            "success": ("#16a34a", "#15803d", "#ffffff"),
            "danger": (C["danger"], "#b91c1c", "#ffffff"),
            "secondary": (C["card"], C["card_hover"], C["text"]),
        }
        self._bg, self._hover, self._fg = colors.get(kind, colors["secondary"])
        super().__init__(
            parent,
            text=text,
            bg=self._bg,
            fg=self._fg,
            font=F(9, "bold" if kind in ("primary", "success", "danger") else "normal"),
            padx=padx,
            pady=pady,
            cursor="hand2",
            highlightthickness=1,
            highlightbackground=C["border_strong"] if kind == "secondary" else self._bg,
        )
        self.bind("<Enter>", lambda _e: self._on_hover(True))
        self.bind("<Leave>", lambda _e: self._on_hover(False))
        self.bind("<Button-1>", self._on_click)

    def _on_hover(self, entering):
        if not self._enabled:
            return
        self.configure(bg=self._hover if entering else self._bg)

    def _on_click(self, _e):
        if self._enabled and self._command:
            self._command()

    def set_enabled(self, enabled):
        self._enabled = enabled
        self.configure(
            cursor="hand2" if enabled else "arrow",
            bg=self._bg if enabled else C["surface"],
            fg=self._fg if enabled else C["subtle"],
        )


class Pill(tk.Label):
    def __init__(self, parent, text, bg=None, fg=None):
        super().__init__(
            parent,
            text=text,
            bg=bg or C["accent_soft"],
            fg=fg or C["accent"],
            font=F(8, "bold"),
            padx=8,
            pady=2,
        )


class ServerPresetDialog(tk.Toplevel):
    """Modal dialog for adding or editing a `BrandServerPreset` entry."""

    def __init__(self, parent, preset=None):
        super().__init__(parent)
        self.title("Edit Server Preset" if preset else "Add Server Preset")
        self.configure(bg=C["bg"])
        self.resizable(False, False)
        self.transient(parent)
        self.grab_set()
        self.result = None

        src = preset or {}
        self._var_id = tk.StringVar(value=src.get("id", ""))
        self._var_name = tk.StringVar(value=src.get("name", ""))
        self._var_address = tk.StringVar(value=src.get("address", ""))
        self._var_appcast = tk.StringVar(value=src.get("appcastUrl", ""))
        self._var_secure = tk.BooleanVar(value=bool(src.get("isSecure", True)))
        self._var_default = tk.BooleanVar(value=bool(src.get("isDefault", False)))
        self._var_debug = tk.BooleanVar(value=bool(src.get("isDebugOnly", False)))

        body = tk.Frame(
            self,
            bg=C["card"],
            highlightthickness=1,
            highlightbackground=C["border"],
            padx=18,
            pady=16,
        )
        body.pack(fill="both", expand=True, padx=14, pady=14)

        tk.Label(
            body,
            text="Server Preset Configuration",
            bg=C["card"],
            fg=C["text"],
            font=F(11, "bold"),
        ).pack(anchor="w", pady=(0, 10))

        fields = [
            ("Preset ID *", self._var_id, "e.g. primary, drc, local"),
            ("Display Name *", self._var_name, "e.g. Primary, DRC"),
            ("Address *", self._var_address, "e.g. cs.example.com:29001/csAdmin"),
            ("Appcast URL (optional)", self._var_appcast, "Leave blank to derive from server origin"),
        ]
        for idx, (label, var, hint) in enumerate(fields):
            row = tk.Frame(body, bg=C["card"])
            row.pack(fill="x", pady=4)
            tk.Label(
                row, text=label, width=22, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
            ).pack(side="left")
            entry = tk.Entry(
                row,
                textvariable=var,
                width=42,
                bg=C["surface"],
                fg=C["text"],
                insertbackground=C["text"],
                relief="flat",
                highlightthickness=1,
                highlightbackground=C["border_strong"],
                font=F(9, family=MONO_FONT),
            )
            entry.pack(side="left", ipady=4)
            if idx == 0:
                entry.focus_set()
            tk.Label(
                body, text=hint, bg=C["card"], fg=C["subtle"], font=F(8)
            ).pack(anchor="w", padx=(162, 0), pady=(0, 2))

        checks = tk.Frame(body, bg=C["card"])
        checks.pack(fill="x", pady=(8, 12))
        for text, var in (
            ("Use HTTPS (isSecure)", self._var_secure),
            ("Default Server (isDefault)", self._var_default),
            ("Debug Builds Only (isDebugOnly)", self._var_debug),
        ):
            tk.Checkbutton(
                checks,
                text=text,
                variable=var,
                bg=C["card"],
                fg=C["text"],
                selectcolor=C["surface"],
                activebackground=C["card"],
                activeforeground=C["text"],
                font=F(9),
            ).pack(side="left", padx=(0, 14))

        actions = tk.Frame(body, bg=C["card"])
        actions.pack(fill="x", pady=(6, 0))
        FlatButton(actions, text="Save Preset", command=self._on_ok, kind="primary").pack(
            side="right"
        )
        FlatButton(actions, text="Cancel", command=self.destroy, kind="secondary").pack(
            side="right", padx=(0, 8)
        )

        self.bind("<Return>", lambda _e: self._on_ok())
        self.bind("<Escape>", lambda _e: self.destroy())
        self.update_idletasks()
        x = parent.winfo_rootx() + (parent.winfo_width() - self.winfo_width()) // 2
        y = parent.winfo_rooty() + (parent.winfo_height() - self.winfo_height()) // 2
        self.geometry(f"+{max(0, x)}+{max(0, y)}")
        self.wait_window(self)

    def _on_ok(self):
        sid = self._var_id.get().strip()
        name = self._var_name.get().strip()
        addr = self._var_address.get().strip()
        if not sid or not name or not addr:
            messagebox.showerror(
                "Missing Fields",
                "Preset ID, Display Name, and Address are required.",
                parent=self,
            )
            return
        self.result = {
            "id": sid,
            "name": name,
            "address": addr,
            "isSecure": bool(self._var_secure.get()),
            "isDefault": bool(self._var_default.get()),
            "isDebugOnly": bool(self._var_debug.get()),
            "appcastUrl": self._var_appcast.get().strip(),
        }
        self.destroy()


class BrandManagerGUI(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("CS Admin — Brand Manager & Windows Release Studio")
        self.geometry("1180x780")
        self.minsize(980, 660)
        self.configure(bg=C["bg"])

        self._brands = self._discover_brands()
        self._active_brand = self._read_active_brand()
        self._selected_brand = (
            self._active_brand
            if self._active_brand in self._brands
            else (self._brands[0] if self._brands else DEFAULT_BRAND)
        )
        self._active_tab = "overview"
        self._running_proc = None
        self._log_queue = queue.Queue()
        self._icon_cache = {}
        self._key_status = {}
        self._config_dirty = False
        self._config_editor_state = None

        # Release Studio state variables
        self.var_mode = tk.StringVar(value="appcast")
        self.var_bump = tk.StringVar(value="patch")
        self.var_custom_version = tk.StringVar(value="")
        self.var_urgency = tk.StringVar(value="normal")
        self.var_below = tk.StringVar(value="")
        self.var_base_url = tk.StringVar(value="")
        self.var_dll_dir = tk.StringVar(value="")
        self.var_key_path = tk.StringVar(value="")
        self.var_installer = tk.BooleanVar(value=False)
        self.var_zip = tk.BooleanVar(value=False)
        self.var_appcast = tk.BooleanVar(value=True)
        self.var_skip_build = tk.BooleanVar(value=False)
        self.var_clean = tk.BooleanVar(value=False)
        self.var_open = tk.BooleanVar(value=True)
        self.var_allow_unsigned = tk.BooleanVar(value=False)

        self._build_ui()
        self._select_brand(self._selected_brand)
        self.protocol("WM_DELETE_WINDOW", self._on_close)
        self.after(80, self._poll_logs)

    def _discover_brands(self):
        found = set()
        if os.path.isdir(CONFIGS_DIR):
            for name in os.listdir(CONFIGS_DIR):
                if name.endswith("_config.dart"):
                    found.add(name[: -len("_config.dart")])
        if os.path.isdir(BRANDS_DIR):
            for name in os.listdir(BRANDS_DIR):
                if os.path.isdir(os.path.join(BRANDS_DIR, name)):
                    found.add(name)
        ordered = sorted(found)
        if DEFAULT_BRAND in ordered:
            ordered.remove(DEFAULT_BRAND)
            ordered.insert(0, DEFAULT_BRAND)
        return ordered

    def _read_active_brand(self):
        if os.path.exists(CURRENT_BRAND_FILE):
            with open(CURRENT_BRAND_FILE, "r", encoding="utf-8") as fh:
                val = fh.read().strip()
                if val:
                    return val
        return DEFAULT_BRAND

    def _build_ui(self):
        root_pane = tk.Frame(self, bg=C["bg"])
        root_pane.pack(fill="both", expand=True)

        # Left sidebar
        self._sidebar = tk.Frame(
            root_pane,
            bg=C["sidebar"],
            width=250,
            highlightthickness=1,
            highlightbackground=C["border"],
        )
        self._sidebar.pack(side="left", fill="y")
        self._sidebar.pack_propagate(False)
        self._build_sidebar()

        # Right main area + bottom console
        right = tk.Frame(root_pane, bg=C["bg"])
        right.pack(side="left", fill="both", expand=True)

        self._header_frame = tk.Frame(
            right,
            bg=C["surface"],
            highlightthickness=1,
            highlightbackground=C["border"],
        )
        self._header_frame.pack(fill="x")

        self._tab_frame = tk.Frame(right, bg=C["bg"])
        self._tab_frame.pack(fill="x", padx=20, pady=(12, 0))

        self._content_frame = tk.Frame(right, bg=C["bg"])
        self._content_frame.pack(fill="both", expand=True, padx=20, pady=12)

        self._build_console(right)

    def _build_sidebar(self):
        top = tk.Frame(self._sidebar, bg=C["sidebar"])
        top.pack(fill="x", padx=16, pady=(18, 12))
        tk.Label(
            top, text="CS Admin Studio", bg=C["sidebar"], fg=C["text"], font=F(13, "bold")
        ).pack(anchor="w")
        tk.Label(
            top,
            text="Windows Brand & Release Manager",
            bg=C["sidebar"],
            fg=C["muted"],
            font=F(8),
        ).pack(anchor="w", pady=(2, 0))

        tk.Frame(self._sidebar, bg=C["border"], height=1).pack(fill="x", padx=12)

        tk.Label(
            self._sidebar,
            text="BRANDS",
            bg=C["sidebar"],
            fg=C["subtle"],
            font=F(8, "bold"),
        ).pack(anchor="w", padx=16, pady=(14, 6))

        self._brand_list_frame = tk.Frame(self._sidebar, bg=C["sidebar"])
        self._brand_list_frame.pack(fill="both", expand=True, padx=10)

        bottom = tk.Frame(self._sidebar, bg=C["sidebar"])
        bottom.pack(fill="x", padx=12, pady=14)
        FlatButton(
            bottom,
            text="Validate All Brands",
            command=lambda: self._run_cli(["validate"]),
            kind="secondary",
        ).pack(fill="x", pady=(0, 8))
        FlatButton(
            bottom,
            text=f"Reset to {DEFAULT_BRAND}",
            command=lambda: self._run_cli(["reset"], refresh_after=True),
            kind="secondary",
        ).pack(fill="x")

    def _render_sidebar_brands(self):
        for w in self._brand_list_frame.winfo_children():
            w.destroy()

        for brand_id in self._brands:
            info = parse_brand_dart(brand_id)
            hist = load_releases(brand_id)
            latest = (
                hist["releases"][0]["version"]
                if hist.get("releases")
                else "1.0.0+1"
            )
            is_selected = brand_id == self._selected_brand
            is_active = brand_id == self._active_brand
            bg = C["selected"] if is_selected else C["sidebar"]

            row = tk.Frame(
                self._brand_list_frame,
                bg=bg,
                cursor="hand2",
                highlightthickness=1,
                highlightbackground=C["accent"] if is_selected else C["sidebar"],
            )
            row.pack(fill="x", pady=3)

            inner = tk.Frame(row, bg=bg)
            inner.pack(fill="x", padx=10, pady=8)

            icon_path = os.path.join(BRANDS_DIR, brand_id, "icon.png")
            img_obj = self._icon_cache.get((brand_id, 28))
            if img_obj is None and os.path.exists(icon_path):
                img_obj = load_brand_icon(icon_path, 28)
                self._icon_cache[(brand_id, 28)] = img_obj
            if img_obj is not None:
                ic = tk.Label(inner, image=img_obj, bg=bg)
                ic.pack(side="left", padx=(0, 10))
            else:
                make_avatar(inner, brand_id, 28, bg).pack(side="left", padx=(0, 10))

            text_col = tk.Frame(inner, bg=bg)
            text_col.pack(side="left", fill="x", expand=True)

            title_row = tk.Frame(text_col, bg=bg)
            title_row.pack(fill="x")
            tk.Label(
                title_row,
                text=brand_id.upper(),
                bg=bg,
                fg=C["text"],
                font=F(9, "bold"),
            ).pack(side="left")
            if is_active:
                Pill(title_row, "ACTIVE", bg=C["success_bg"], fg=C["success"]).pack(
                    side="right"
                )

            sub = f"{info['securitiesCode'] or '—'} • v{latest}"
            tk.Label(
                text_col, text=sub, bg=bg, fg=C["muted"], font=F(8)
            ).pack(anchor="w")

            for widget in [row, inner, text_col, title_row] + list(
                text_col.winfo_children()
            ) + list(title_row.winfo_children()):
                widget.bind(
                    "<Button-1>",
                    lambda _e, bid=brand_id: self._select_brand(bid),
                )

    def _on_close(self):
        if not self._confirm_discard_unsaved():
            return
        self.destroy()

    def _confirm_discard_unsaved(self):
        if not self._config_dirty:
            return True
        ans = messagebox.askyesnocancel(
            "Unsaved Config Changes",
            f"Brand '{self._selected_brand}' has unsaved config changes.\n\n"
            "Save changes before leaving?",
            parent=self,
        )
        if ans is None:
            return False
        if ans is True:
            return self._save_properties_form()
        self._config_dirty = False
        return True

    def _select_brand(self, brand_id, force=False):
        if not force and brand_id != self._selected_brand:
            if not self._confirm_discard_unsaved():
                return
        self._config_dirty = False
        self._selected_brand = brand_id
        self._active_brand = self._read_active_brand()
        info = parse_brand_dart(brand_id)
        if info["useAppUpdate"]:
            self.var_mode.set("appcast")
        else:
            self.var_mode.set("complete")
        self._render_sidebar_brands()
        self._render_header()
        self._render_tabs()
        self._render_content()
        self._refresh_key_status_async(brand_id)

    def _render_header(self):
        for w in self._header_frame.winfo_children():
            w.destroy()

        brand_id = self._selected_brand
        info = parse_brand_dart(brand_id)
        hist = load_releases(brand_id)
        latest = (
            hist["releases"][0]["version"] if hist.get("releases") else "1.0.0+1"
        )
        is_active = brand_id == self._active_brand

        wrap = tk.Frame(self._header_frame, bg=C["surface"])
        wrap.pack(fill="x", padx=20, pady=14)

        left = tk.Frame(wrap, bg=C["surface"])
        left.pack(side="left", fill="x", expand=True)

        icon_path = os.path.join(BRANDS_DIR, brand_id, "icon.png")
        img_obj = self._icon_cache.get((brand_id, 40))
        if img_obj is None and os.path.exists(icon_path):
            img_obj = load_brand_icon(icon_path, 40)
            self._icon_cache[(brand_id, 40)] = img_obj
        if img_obj is not None:
            tk.Label(left, image=img_obj, bg=C["surface"]).pack(
                side="left", padx=(0, 14)
            )
        else:
            make_avatar(left, brand_id, 40, C["surface"]).pack(
                side="left", padx=(0, 14)
            )

        meta = tk.Frame(left, bg=C["surface"])
        meta.pack(side="left", fill="x")

        r1 = tk.Frame(meta, bg=C["surface"])
        r1.pack(anchor="w")
        tk.Label(
            r1,
            text=f"{info['appName']} — {brand_id.upper()}",
            bg=C["surface"],
            fg=C["text"],
            font=F(14, "bold"),
        ).pack(side="left")
        Pill(r1, f"v{latest}").pack(side="left", padx=(10, 0))
        if is_active:
            Pill(r1, "ACTIVE BRAND", bg=C["success_bg"], fg=C["success"]).pack(
                side="left", padx=(6, 0)
            )
        if info["useAppUpdate"]:
            Pill(r1, "AUTO-UPDATE ON", bg=C["info_bg"], fg=C["info"]).pack(
                side="left", padx=(6, 0)
            )

        tk.Label(
            meta,
            text=f"{info['securitiesName']} ({info['securitiesCode']})  •  {info['execName']}  •  {info['bundleId']}",
            bg=C["surface"],
            fg=C["muted"],
            font=F(9),
        ).pack(anchor="w", pady=(3, 0))

        actions = tk.Frame(wrap, bg=C["surface"])
        actions.pack(side="right")
        FlatButton(
            actions,
            text="Apply Brand",
            command=lambda: self._run_cli(["apply", brand_id], refresh_after=True),
            kind="primary",
        ).pack(side="left", padx=(0, 8))
        FlatButton(
            actions,
            text="Open Release Folder",
            command=lambda: self._run_cli(["open", brand_id]),
            kind="secondary",
        ).pack(side="left")

    def _render_tabs(self):
        for w in self._tab_frame.winfo_children():
            w.destroy()

        tabs = [
            ("overview", "Overview"),
            ("release", "Release Studio"),
            ("history", "Release History"),
            ("keys", "Update Keys (ECDSA)"),
            ("properties", "Properties"),
        ]
        for tid, label in tabs:
            active = tid == self._active_tab
            btn = tk.Label(
                self._tab_frame,
                text=label,
                bg=C["card"] if active else C["bg"],
                fg=C["accent"] if active else C["muted"],
                font=F(9, "bold" if active else "normal"),
                padx=14,
                pady=8,
                cursor="hand2",
                highlightthickness=1,
                highlightbackground=C["accent"] if active else C["border"],
            )
            btn.pack(side="left", padx=(0, 6))
            btn.bind("<Button-1>", lambda _e, t=tid: self._switch_tab(t))

    def _switch_tab(self, tab_id):
        if tab_id == self._active_tab:
            return
        if self._active_tab == "properties" and not self._confirm_discard_unsaved():
            return
        self._active_tab = tab_id
        self._render_tabs()
        self._render_content()

    def _render_content(self):
        for w in self._content_frame.winfo_children():
            w.destroy()

        if self._active_tab == "overview":
            self._build_overview_tab()
        elif self._active_tab == "release":
            self._build_release_tab()
        elif self._active_tab == "history":
            self._build_history_tab()
        elif self._active_tab == "keys":
            self._build_keys_tab()
        elif self._active_tab == "properties":
            self._build_properties_tab()

    def _make_card(self, parent, title):
        card = tk.Frame(
            parent,
            bg=C["card"],
            highlightthickness=1,
            highlightbackground=C["border"],
        )
        card.pack(fill="x", pady=(0, 12))
        tk.Label(
            card, text=title, bg=C["card"], fg=C["text"], font=F(10, "bold")
        ).pack(anchor="w", padx=16, pady=(12, 8))
        body = tk.Frame(card, bg=C["card"])
        body.pack(fill="x", padx=16, pady=(0, 14))
        return body

    # ------------------------------------------------------------------ Overview
    def _build_overview_tab(self):
        brand_id = self._selected_brand
        info = parse_brand_dart(brand_id)
        hist = load_releases(brand_id)
        latest = (
            hist["releases"][0]["version"] if hist.get("releases") else "1.0.0+1"
        )

        id_body = self._make_card(self._content_frame, "Brand Identity & Configuration")
        rows = [
            ("Brand ID", brand_id),
            ("Application Name", info["appName"]),
            ("Securities", f"{info['securitiesName']} ({info['securitiesCode']})"),
            ("Executable", info["execName"]),
            ("Bundle ID", info["bundleId"]),
            ("Inno Setup AppId", info["innoSetupAppId"]),
            ("Latest Version", latest),
            (
                "Auto-Update Feed",
                (info["appcastUrl"] or "(derived from server origin)")
                if info["useAppUpdate"]
                else "Disabled (useAppUpdate => false)",
            ),
        ]
        for label, value in rows:
            r = tk.Frame(id_body, bg=C["card"])
            r.pack(fill="x", pady=2)
            tk.Label(
                r, text=label, width=20, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
            ).pack(side="left")
            tk.Label(
                r, text=value, anchor="w", bg=C["card"], fg=C["text"], font=F(9, "bold")
            ).pack(side="left")

        # Color swatch row
        cr = tk.Frame(id_body, bg=C["card"])
        cr.pack(fill="x", pady=(6, 2))
        tk.Label(
            cr, text="Primary Colors", width=20, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
        ).pack(side="left")
        for label, hex_color in (
            ("Light", info["primaryColor"]),
            ("Dark", info["primaryDarkColor"]),
        ):
            swatch = tk.Frame(
                cr, bg=hex_color, width=16, height=16, highlightthickness=1, highlightbackground=C["border_strong"]
            )
            swatch.pack(side="left", padx=(0, 6))
            swatch.pack_propagate(False)
            tk.Label(
                cr, text=f"{label}: {hex_color}", bg=C["card"], fg=C["text"], font=F(8)
            ).pack(side="left", padx=(0, 14))

        # Assets check card
        asset_body = self._make_card(self._content_frame, "Brand Assets & Files")
        checks = [
            ("Master Icon (PNG)", os.path.join(BRANDS_DIR, brand_id, "icon.png")),
            ("Windows Icon (ICO)", os.path.join(BRANDS_DIR, brand_id, "app_icon.ico")),
            (
                "Login Company Logo",
                os.path.join(BRANDS_DIR, brand_id, "assets", "launcher_logo.png"),
            ),
            (
                "Login Illustration",
                os.path.join(BRANDS_DIR, brand_id, "assets", "login_illustration.png"),
            ),
            (
                "ECDSA Public Key",
                os.path.join(BRANDS_DIR, brand_id, "update", "windows_update_pub.pem"),
            ),
            (
                "Release History",
                os.path.join(BRANDS_DIR, brand_id, "releases.json"),
            ),
        ]
        for label, path in checks:
            exists = os.path.exists(path)
            size_kb = f"{os.path.getsize(path) / 1024:.1f} KB" if exists else "Not set"
            r = tk.Frame(asset_body, bg=C["card"])
            r.pack(fill="x", pady=2)
            tk.Label(
                r, text=label, width=22, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
            ).pack(side="left")
            Pill(
                r,
                "READY" if exists else "OPTIONAL",
                bg=C["success_bg"] if exists else C["surface"],
                fg=C["success"] if exists else C["subtle"],
            ).pack(side="left", padx=(0, 10))
            tk.Label(
                r,
                text=f"{os.path.relpath(path, WORKSPACE_ROOT)} ({size_kb})",
                bg=C["card"],
                fg=C["text"] if exists else C["subtle"],
                font=F(8, family=MONO_FONT),
            ).pack(side="left")

        btn_row = tk.Frame(self._content_frame, bg=C["bg"])
        btn_row.pack(fill="x", pady=(4, 0))
        FlatButton(
            btn_row,
            text=f"Validate {brand_id}",
            command=lambda: self._run_cli(["validate", brand_id]),
            kind="secondary",
        ).pack(side="left", padx=(0, 8))
        FlatButton(
            btn_row,
            text="Install Git Hook",
            command=lambda: self._run_cli(["install-hooks"]),
            kind="secondary",
        ).pack(side="left")

    # ------------------------------------------------------------ Release Studio
    def _build_release_tab(self):
        brand_id = self._selected_brand
        info = parse_brand_dart(brand_id)
        hist = load_releases(brand_id)
        current_ver = (
            hist["releases"][0]["version"] if hist.get("releases") else "2.0.12+13"
        )

        canvas = tk.Canvas(self._content_frame, bg=C["bg"], highlightthickness=0)
        sb = ttk.Scrollbar(self._content_frame, orient="vertical", command=canvas.yview)
        inner = tk.Frame(canvas, bg=C["bg"])
        inner.bind(
            "<Configure>",
            lambda _e: canvas.configure(scrollregion=canvas.bbox("all")),
        )
        win_id = canvas.create_window((0, 0), window=inner, anchor="nw")
        canvas.bind(
            "<Configure>", lambda e: canvas.itemconfigure(win_id, width=e.width)
        )
        canvas.configure(yscrollcommand=sb.set)
        canvas.pack(side="left", fill="both", expand=True)
        sb.pack(side="right", fill="y")

        # 1. Mode selection
        mode_body = self._make_card(inner, "1. Packaging Mode (Windows x64)")
        modes = [
            ("standard", "Standard", "Build Flutter Windows + bundle runtime DLLs"),
            ("appcast", "Appcast (ECDSA)", "Build + ECDSA-signed ZIP + appcast.xml & CHANGELOG"),
            (
                "complete",
                "Complete",
                "Build + Setup.exe + Appcast"
                if info["useAppUpdate"]
                else "Build + Setup.exe + Portable ZIP",
            ),
            ("custom", "Custom", "Choose individual steps manually"),
        ]
        m_row = tk.Frame(mode_body, bg=C["card"])
        m_row.pack(fill="x")
        for mid, title, desc in modes:
            f = tk.Frame(
                m_row,
                bg=C["surface"],
                highlightthickness=1,
                highlightbackground=C["border"],
            )
            f.pack(side="left", fill="both", expand=True, padx=(0, 8))
            rb = tk.Radiobutton(
                f,
                text=title,
                variable=self.var_mode,
                value=mid,
                bg=C["surface"],
                fg=C["text"],
                selectcolor=C["bg"],
                activebackground=C["surface"],
                activeforeground=C["text"],
                font=F(9, "bold"),
                command=self._update_release_preview,
            )
            rb.pack(anchor="w", padx=8, pady=(6, 0))
            tk.Label(
                f,
                text=desc,
                bg=C["surface"],
                fg=C["muted"],
                font=F(8),
                wraplength=170,
                justify="left",
            ).pack(anchor="w", padx=10, pady=(2, 8))

        opt_row = tk.Frame(mode_body, bg=C["card"])
        opt_row.pack(fill="x", pady=(10, 0))
        for text, var in [
            ("Inno Setup (--installer)", self.var_installer),
            ("Portable ZIP (--zip)", self.var_zip),
            ("Appcast (--appcast)", self.var_appcast),
            ("Skip Build", self.var_skip_build),
            ("Clean First", self.var_clean),
            ("Open Folder", self.var_open),
            ("Allow Unsigned", self.var_allow_unsigned),
        ]:
            tk.Checkbutton(
                opt_row,
                text=text,
                variable=var,
                bg=C["card"],
                fg=C["muted"],
                selectcolor=C["bg"],
                activebackground=C["card"],
                activeforeground=C["text"],
                font=F(8),
                command=self._update_release_preview,
            ).pack(side="left", padx=(0, 10))

        # 2. Version & Urgency
        ver_body = self._make_card(
            inner, f"2. Version & Appcast Urgency (Current: {current_ver})"
        )
        b_row = tk.Frame(ver_body, bg=C["card"])
        b_row.pack(fill="x")
        for btype in ("none", "revision", "patch", "minor", "major", "custom"):
            label = (
                f"{btype} ({bump_version(current_ver, btype)})"
                if btype != "custom"
                else "custom"
            )
            tk.Radiobutton(
                b_row,
                text=label,
                variable=self.var_bump,
                value=btype,
                bg=C["card"],
                fg=C["text"],
                selectcolor=C["bg"],
                activebackground=C["card"],
                activeforeground=C["text"],
                font=F(8),
                command=self._update_release_preview,
            ).pack(side="left", padx=(0, 10))

        extra_row = tk.Frame(ver_body, bg=C["card"])
        extra_row.pack(fill="x", pady=(10, 0))
        tk.Label(
            extra_row, text="Custom Version:", bg=C["card"], fg=C["muted"], font=F(8)
        ).pack(side="left")
        e_ver = tk.Entry(
            extra_row,
            textvariable=self.var_custom_version,
            width=14,
            bg=C["surface"],
            fg=C["text"],
            insertbackground=C["text"],
            relief="flat",
        )
        e_ver.pack(side="left", padx=(6, 18))
        e_ver.bind("<KeyRelease>", lambda _e: self._update_release_preview())

        tk.Label(
            extra_row, text="Urgency:", bg=C["card"], fg=C["muted"], font=F(8)
        ).pack(side="left")
        for u in ("normal", "critical", "forced"):
            tk.Radiobutton(
                extra_row,
                text=u.capitalize(),
                variable=self.var_urgency,
                value=u,
                bg=C["card"],
                fg=C["text"],
                selectcolor=C["bg"],
                activebackground=C["card"],
                activeforeground=C["text"],
                font=F(8),
                command=self._update_release_preview,
            ).pack(side="left", padx=(4, 8))

        tk.Label(
            extra_row, text="Below:", bg=C["card"], fg=C["muted"], font=F(8)
        ).pack(side="left", padx=(10, 0))
        e_below = tk.Entry(
            extra_row,
            textvariable=self.var_below,
            width=14,
            bg=C["surface"],
            fg=C["text"],
            insertbackground=C["text"],
            relief="flat",
        )
        e_below.pack(side="left", padx=(6, 0))
        e_below.bind("<KeyRelease>", lambda _e: self._update_release_preview())

        # 3. Release notes & optional overrides
        notes_body = self._make_card(inner, "3. Release Notes & Optional Overrides")
        tk.Label(
            notes_body,
            text="One bullet per line (used in CHANGELOG.md and appcast.xml):",
            bg=C["card"],
            fg=C["muted"],
            font=F(8),
        ).pack(anchor="w")
        self._notes_text = tk.Text(
            notes_body,
            height=4,
            bg=C["surface"],
            fg=C["text"],
            insertbackground=C["text"],
            font=F(9),
            relief="flat",
            padx=8,
            pady=6,
        )
        self._notes_text.pack(fill="x", pady=(4, 10))
        self._notes_text.insert("1.0", "Maintenance and stability improvements")

        ov_row = tk.Frame(notes_body, bg=C["card"])
        ov_row.pack(fill="x")
        for label, var in [
            ("Base URL:", self.var_base_url),
            ("DLL Dir:", self.var_dll_dir),
            ("ECDSA Key:", self.var_key_path),
        ]:
            tk.Label(ov_row, text=label, bg=C["card"], fg=C["muted"], font=F(8)).pack(
                side="left"
            )
            ent = tk.Entry(
                ov_row,
                textvariable=var,
                width=22,
                bg=C["surface"],
                fg=C["text"],
                insertbackground=C["text"],
                relief="flat",
            )
            ent.pack(side="left", padx=(4, 12))
            ent.bind("<KeyRelease>", lambda _e: self._update_release_preview())

        # 4. Command preview & Run
        run_body = self._make_card(inner, "4. Execute Release")
        self._cmd_preview = tk.Label(
            run_body,
            text="",
            bg=C["console_bg"],
            fg=C["accent"],
            font=F(8, family=MONO_FONT),
            anchor="w",
            justify="left",
            padx=10,
            pady=8,
            wraplength=760,
        )
        self._cmd_preview.pack(fill="x", pady=(0, 10))

        act = tk.Frame(run_body, bg=C["card"])
        act.pack(fill="x")
        self._btn_run_release = FlatButton(
            act,
            text="Run Windows Release",
            command=self._execute_release,
            kind="success",
        )
        self._btn_run_release.pack(side="left", padx=(0, 8))
        FlatButton(
            act,
            text="Stop Process",
            command=self._stop_running,
            kind="danger",
        ).pack(side="left")

        self._update_release_preview()

    def _build_release_args(self):
        brand_id = self._selected_brand
        mode = self.var_mode.get()
        args = ["release", "windows", "--brand", brand_id, "--yes"]
        if mode == "appcast":
            args.append("--appcast")
        elif mode == "complete":
            args.append("--complete")
        elif mode == "custom":
            if self.var_installer.get():
                args.append("--installer")
            if self.var_zip.get():
                args.append("--zip")
            if self.var_appcast.get():
                args.append("--appcast")

        if self.var_skip_build.get():
            args.append("--skip-build")
        if self.var_clean.get():
            args.append("--clean")
        if self.var_open.get():
            args.append("--open")
        if self.var_allow_unsigned.get():
            args.append("--allow-unsigned")

        needs_appcast = mode in ("appcast", "complete") or (
            mode == "custom" and self.var_appcast.get()
        )
        if needs_appcast:
            bump = self.var_bump.get()
            custom_ver = self.var_custom_version.get().strip()
            if bump == "custom" and custom_ver:
                args.extend(["--version", custom_ver])
            elif bump != "custom":
                args.extend(["--bump", bump])
            args.extend(["--update-type", self.var_urgency.get()])
            below = self.var_below.get().strip()
            if below:
                args.extend(["--below", below])
            if hasattr(self, "_notes_text") and self._notes_text.winfo_exists():
                raw_notes = self._notes_text.get("1.0", "end").strip()
                lines = [ln.strip() for ln in raw_notes.splitlines() if ln.strip()]
                if lines:
                    args.extend(["--notes", "; ".join(lines)])
            base_url = self.var_base_url.get().strip()
            if base_url:
                args.extend(["--base-url", base_url])

        dll_dir = self.var_dll_dir.get().strip()
        if dll_dir:
            args.extend(["--dll-dir", dll_dir])
        key_path = self.var_key_path.get().strip()
        if key_path:
            args.extend(["--key", key_path])
        return args

    def _update_release_preview(self):
        if not hasattr(self, "_cmd_preview") or not self._cmd_preview.winfo_exists():
            return
        args = self._build_release_args()
        self._cmd_preview.configure(
            text="dart app_config/app_config.dart " + " ".join(
                f'"{a}"' if " " in a else a for a in args
            )
        )

    def _execute_release(self):
        args = self._build_release_args()
        self._run_cli(args, refresh_after=True)

    # ----------------------------------------------------------- Release History
    def _build_history_tab(self):
        brand_id = self._selected_brand
        hist = load_releases(brand_id)
        releases = hist.get("releases", [])

        body = self._make_card(
            self._content_frame,
            f"Release History ({len(releases)} entry/entries — releases.json)",
        )
        if not releases:
            tk.Label(
                body, text="No releases recorded yet.", bg=C["card"], fg=C["muted"]
            ).pack(anchor="w")
            return

        for entry in releases[:12]:
            box = tk.Frame(
                body,
                bg=C["surface"],
                highlightthickness=1,
                highlightbackground=C["border"],
            )
            box.pack(fill="x", pady=(0, 8))
            top = tk.Frame(box, bg=C["surface"])
            top.pack(fill="x", padx=12, pady=(8, 4))
            tk.Label(
                top,
                text=f"v{entry.get('version', '?')}",
                bg=C["surface"],
                fg=C["text"],
                font=F(10, "bold"),
            ).pack(side="left")
            date_str = (entry.get("date") or "")[:10]
            tk.Label(
                top, text=f"  •  {date_str}", bg=C["surface"], fg=C["muted"], font=F(8)
            ).pack(side="left")
            urg = entry.get("urgency", "normal")
            Pill(
                top,
                urg.upper(),
                bg=C["danger_bg"] if urg == "forced" else (C["warning_bg"] if urg == "critical" else C["card"]),
                fg=C["danger"] if urg == "forced" else (C["warning"] if urg == "critical" else C["muted"]),
            ).pack(side="right")

            win_art = (entry.get("platforms") or {}).get("windows")
            if win_art:
                sig_ok = bool(win_art.get("ecdsaSignature"))
                size_mb = (win_art.get("length") or 0) / (1024 * 1024)
                tk.Label(
                    box,
                    text=f"Windows ZIP: {win_art.get('file')} ({size_mb:.2f} MB)  •  ECDSA: {'SIGNED' if sig_ok else 'UNSIGNED'}",
                    bg=C["surface"],
                    fg=C["success"] if sig_ok else C["warning"],
                    font=F(8, family=MONO_FONT),
                ).pack(anchor="w", padx=12, pady=(0, 4))

            for note in entry.get("notes") or []:
                tk.Label(
                    box,
                    text=f"• {note}",
                    bg=C["surface"],
                    fg=C["muted"],
                    font=F(8),
                ).pack(anchor="w", padx=16, pady=1)
            tk.Frame(box, bg=C["surface"], height=6).pack()

    # --------------------------------------------------------------- Update Keys
    def _build_keys_tab(self):
        brand_id = self._selected_brand
        status = self._key_status.get(brand_id)

        body = self._make_card(
            self._content_frame,
            f"ECDSA P-256 Appcast Signing Keys — {brand_id.upper()}",
        )
        if not status:
            tk.Label(
                body, text="Checking key status...", bg=C["card"], fg=C["muted"]
            ).pack(anchor="w")
        else:
            ready = status.get("readyToSign", False)
            r0 = tk.Frame(body, bg=C["card"])
            r0.pack(fill="x", pady=(0, 8))
            Pill(
                r0,
                "READY TO SIGN" if ready else "NOT CONFIGURED",
                bg=C["success_bg"] if ready else C["warning_bg"],
                fg=C["success"] if ready else C["warning"],
            ).pack(side="left")

            for label, val in [
                ("OpenSSL", status.get("opensslPath") or "Not found"),
                (
                    "Private Key",
                    f"{'FOUND' if status.get('hasPrivateKey') else 'MISSING'} — {status.get('privateKeyPath')}",
                ),
                (
                    "Public Key",
                    f"{'FOUND' if status.get('hasPublicKey') else 'MISSING'} — {status.get('publicKeyPath')}",
                ),
            ]:
                r = tk.Frame(body, bg=C["card"])
                r.pack(fill="x", pady=3)
                tk.Label(
                    r, text=label, width=16, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
                ).pack(side="left")
                tk.Label(
                    r, text=val, anchor="w", bg=C["card"], fg=C["text"], font=F(8, family=MONO_FONT)
                ).pack(side="left")

        btns = tk.Frame(body, bg=C["card"])
        btns.pack(fill="x", pady=(12, 0))
        FlatButton(
            btns,
            text="Refresh Status",
            command=lambda: self._refresh_key_status_async(brand_id),
            kind="secondary",
        ).pack(side="left", padx=(0, 8))
        FlatButton(
            btns,
            text="Generate New Keypair",
            command=lambda: self._generate_keys(brand_id),
            kind="primary",
        ).pack(side="left")

    def _generate_keys(self, brand_id):
        status = self._key_status.get(brand_id) or {}
        force = False
        if status.get("hasPrivateKey") and not status.get("usesSharedPrivateKey"):
            if not messagebox.askyesno(
                "Replace ECDSA Key?",
                f"A private key already exists for '{brand_id}'.\n"
                "Replacing it breaks updates for already-installed apps!\n\n"
                "Force replace anyway?",
            ):
                return
            force = True
        cmd = ["keys", "generate", "--brand", brand_id]
        if force:
            cmd.append("--force")
        self._run_cli(cmd, refresh_after=True)

    def _refresh_key_status_async(self, brand_id):
        def worker():
            try:
                dart_bin = resolve_dart_bin()
                proc = subprocess.run(
                    [dart_bin, DART_CLI, "keys", "status", "--brand", brand_id, "--json"],
                    cwd=WORKSPACE_ROOT,
                    capture_output=True,
                    text=True,
                    creationflags=0x08000000 if IS_WIN else 0,
                )
                if proc.returncode == 0 and proc.stdout.strip():
                    data = json.loads(proc.stdout.strip().splitlines()[-1])
                    self._key_status[brand_id] = data
                    self.after(0, self._maybe_refresh_keys_tab)
            except Exception:
                pass

        threading.Thread(target=worker, daemon=True).start()

    def _maybe_refresh_keys_tab(self):
        if self._active_tab == "keys":
            self._render_content()

    # ---------------------------------------------------------------- Properties
    def _build_properties_tab(self):
        brand_id = self._selected_brand
        info = parse_brand_dart(brand_id)
        self._config_dirty = False

        # Sticky top action bar
        top_bar = tk.Frame(
            self._content_frame,
            bg=C["surface"],
            highlightthickness=1,
            highlightbackground=C["border"],
            padx=14,
            pady=10,
        )
        top_bar.pack(fill="x", pady=(0, 10))

        left_bar = tk.Frame(top_bar, bg=C["surface"])
        left_bar.pack(side="left", fill="x", expand=True)
        tk.Label(
            left_bar,
            text=f"lib/app_config/configs/{brand_id}_config.dart",
            bg=C["surface"],
            fg=C["text"],
            font=F(9, "bold", family=MONO_FONT),
        ).pack(side="left")
        dirty_pill = Pill(
            left_bar,
            "UNSAVED CHANGES",
            bg=C["warning_bg"],
            fg=C["warning"],
        )

        right_bar = tk.Frame(top_bar, bg=C["surface"])
        right_bar.pack(side="right")
        FlatButton(
            right_bar,
            text="Revert",
            command=self._revert_properties_form,
            kind="secondary",
            padx=12,
            pady=5,
        ).pack(side="left", padx=(0, 8))
        FlatButton(
            right_bar,
            text="Save Config",
            command=self._save_properties_form,
            kind="primary",
            padx=14,
            pady=5,
        ).pack(side="left")

        # Scrollable form body
        scroll_host = tk.Frame(self._content_frame, bg=C["bg"])
        scroll_host.pack(fill="both", expand=True)

        canvas = tk.Canvas(scroll_host, bg=C["bg"], highlightthickness=0)
        sb = ttk.Scrollbar(scroll_host, orient="vertical", command=canvas.yview)
        inner = tk.Frame(canvas, bg=C["bg"])
        inner.bind(
            "<Configure>",
            lambda _e: canvas.configure(scrollregion=canvas.bbox("all")),
        )
        win_id = canvas.create_window((0, 0), window=inner, anchor="nw")
        canvas.bind(
            "<Configure>",
            lambda e: canvas.itemconfigure(win_id, width=e.width),
        )
        canvas.configure(yscrollcommand=sb.set)
        canvas.pack(side="left", fill="both", expand=True)
        sb.pack(side="right", fill="y")

        def _on_mousewheel(event):
            if canvas.winfo_exists():
                canvas.yview_scroll(int(-1 * (event.delta / 120)), "units")

        canvas.bind(
            "<Enter>",
            lambda _e: canvas.bind_all("<MouseWheel>", _on_mousewheel),
        )
        canvas.bind("<Leave>", lambda _e: canvas.unbind_all("<MouseWheel>"))

        # Form state variables
        sv = {
            "appName": tk.StringVar(value=info["appName"]),
            "securitiesCode": tk.StringVar(value=info["securitiesCode"]),
            "securitiesName": tk.StringVar(value=info["securitiesName"]),
            "execName": tk.StringVar(value=info["execName"]),
            "bundleId": tk.StringVar(value=info["bundleId"]),
            "innoSetupAppId": tk.StringVar(value=info["innoSetupAppId"]),
            "loginTitle": tk.StringVar(value=info["loginTitle"]),
            "loginSubtitle": tk.StringVar(value=info["loginSubtitle"]),
            "imageCompanyLogo": tk.StringVar(value=info["imageCompanyLogo"]),
            "imageLoginIllustration": tk.StringVar(value=info["imageLoginIllustration"]),
            "primaryColor": tk.StringVar(value=info["primaryColor"]),
            "primaryLightColor": tk.StringVar(
                value=info["primaryLightColor"] or info["primaryColor"]
            ),
            "primaryDarkColor": tk.StringVar(value=info["primaryDarkColor"]),
            "onPrimaryColor": tk.StringVar(
                value=info["onPrimaryColor"] or contrast_on_hex(info["primaryColor"])
            ),
            "onPrimaryLightColor": tk.StringVar(
                value=info["onPrimaryLightColor"]
                or contrast_on_hex(info["primaryLightColor"] or info["primaryColor"])
            ),
            "onPrimaryDarkColor": tk.StringVar(
                value=info["onPrimaryDarkColor"]
                or contrast_on_hex(info["primaryDarkColor"])
            ),
            "appcastUrl": tk.StringVar(value=info["appcastUrl"]),
            "windowsUpdatePublicKeyAsset": tk.StringVar(
                value=info["windowsUpdatePublicKeyAsset"]
            ),
        }
        bv = {
            "primaryLightSame": tk.BooleanVar(
                value=not bool(info["primaryLightColor"])
                or info["primaryLightColor"].upper() == info["primaryColor"].upper()
            ),
            "onPrimaryAuto": tk.BooleanVar(value=not bool(info["onPrimaryColor"])),
            "onPrimaryLightAuto": tk.BooleanVar(
                value=not bool(info["onPrimaryLightColor"])
            ),
            "onPrimaryDarkAuto": tk.BooleanVar(
                value=not bool(info["onPrimaryDarkColor"])
            ),
            "useAppUpdate": tk.BooleanVar(value=bool(info["useAppUpdate"])),
            "enableAppUpdateInDebug": tk.BooleanVar(
                value=bool(info["enableAppUpdateInDebug"])
            ),
        }
        servers = [dict(s) for s in info.get("defaultServers", [])]

        self._config_editor_state = {
            "brandId": brand_id,
            "className": info["className"],
            "docComment": info["docComment"],
            "sv": sv,
            "bv": bv,
            "servers": servers,
            "dirty_pill": dirty_pill,
            "initializing": True,
        }

        def mark_dirty(*_args):
            st = self._config_editor_state
            if not st or st.get("initializing"):
                return
            if not self._config_dirty:
                self._config_dirty = True
                if dirty_pill.winfo_exists():
                    dirty_pill.pack(side="left", padx=(10, 0))

        for var in list(sv.values()) + list(bv.values()):
            var.trace_add("write", mark_dirty)

        def make_entry(parent, var, width=44, readonly=False):
            ent = tk.Entry(
                parent,
                textvariable=var,
                width=width,
                bg=C["bg"] if readonly else C["surface"],
                fg=C["muted"] if readonly else C["text"],
                insertbackground=C["text"],
                relief="flat",
                highlightthickness=1,
                highlightbackground=C["border"] if readonly else C["border_strong"],
                font=F(9, family=MONO_FONT),
                readonlybackground=C["bg"],
                state="readonly" if readonly else "normal",
            )
            return ent

        def add_text_row(card_body, label, var, hint=None, readonly=False, trailing=None):
            r = tk.Frame(card_body, bg=C["card"])
            r.pack(fill="x", pady=4)
            tk.Label(
                r, text=label, width=26, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
            ).pack(side="left")
            ent = make_entry(r, var, width=44, readonly=readonly)
            ent.pack(side="left", fill="x", expand=True, ipady=4)
            if trailing is not None:
                trailing(r)
            if hint:
                tk.Label(
                    card_body, text=hint, bg=C["card"], fg=C["subtle"], font=F(8)
                ).pack(anchor="w", padx=(190, 0), pady=(0, 2))
            return ent

        # ── Card 1: Identity & Binary ─────────────────────────────────────────
        id_card = self._make_card(inner, "Identity & Binary")
        add_text_row(
            id_card,
            "brandId",
            tk.StringVar(value=brand_id),
            hint="Read-only (matches <brandId>_config.dart and brand_registry.dart).",
            readonly=True,
        )
        add_text_row(id_card, "appName *", sv["appName"])
        add_text_row(
            id_card,
            "securitiesCode *",
            sv["securitiesCode"],
            hint="Uppercase 2–6 character broker code (e.g. EL, AF, OD, RDV).",
        )
        add_text_row(id_card, "securitiesName *", sv["securitiesName"])
        add_text_row(
            id_card,
            "execName *",
            sv["execName"],
            hint="Windows executable filename (default: cs_admin.exe).",
        )
        add_text_row(
            id_card,
            "bundleId *",
            sv["bundleId"],
            hint="Reverse-DNS identifier (e.g. com.evergreen.csadmin).",
        )
        add_text_row(
            id_card,
            "innoSetupAppId *",
            sv["innoSetupAppId"],
            hint="Inno Setup GUID format: {{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}",
            trailing=lambda row: FlatButton(
                row,
                text="Generate GUID",
                command=lambda: sv["innoSetupAppId"].set(generate_inno_guid()),
                kind="secondary",
                padx=10,
                pady=3,
            ).pack(side="left", padx=(8, 0)),
        )

        # ── Card 2: Login Screen Texts ────────────────────────────────────────
        login_card = self._make_card(inner, "Login Screen Texts")
        add_text_row(
            login_card,
            "loginTitle",
            sv["loginTitle"],
            hint=f"Default: '{BRAND_DEFAULTS['loginTitle']}'",
        )
        add_text_row(
            login_card,
            "loginSubtitle",
            sv["loginSubtitle"],
            hint=f"Default: '{BRAND_DEFAULTS['loginSubtitle']}'",
        )

        # ── Card 3: Branded Visual Asset Paths ────────────────────────────────
        assets_card = self._make_card(inner, "Branded Visual Asset Paths")
        add_text_row(
            assets_card,
            "imageCompanyLogo",
            sv["imageCompanyLogo"],
            hint=f"Default: '{BRAND_DEFAULTS['imageCompanyLogo']}'",
        )
        add_text_row(
            assets_card,
            "imageLoginIllustration",
            sv["imageLoginIllustration"],
            hint=f"Default: '{BRAND_DEFAULTS['imageLoginIllustration']}'",
        )

        # ── Card 4: Theme Color Overrides ─────────────────────────────────────
        theme_card = self._make_card(inner, "Theme Color Overrides")

        color_refresh_callbacks = []

        def pick_color(var):
            initial = normalize_hex_color(var.get())
            if not HEX_COLOR_RE.match(initial):
                initial = "#06B6D4"
            _, hex_val = colorchooser.askcolor(
                color=initial, title="Choose Color", parent=self
            )
            if hex_val:
                var.set(hex_val.upper())

        def add_primary_color_row(label, var, default_hex, same_as_primary_var=None):
            r = tk.Frame(theme_card, bg=C["card"])
            r.pack(fill="x", pady=4)
            tk.Label(
                r, text=label, width=26, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
            ).pack(side="left")

            swatch = tk.Frame(
                r,
                width=26,
                height=24,
                bg=default_hex,
                cursor="hand2",
                highlightthickness=1,
                highlightbackground=C["border_strong"],
            )
            swatch.pack(side="left", padx=(0, 8))
            swatch.pack_propagate(False)

            ent = make_entry(r, var, width=12)
            ent.pack(side="left", ipady=4)

            pick_btn = FlatButton(
                r,
                text="Pick",
                command=lambda: pick_color(var),
                kind="secondary",
                padx=10,
                pady=3,
            )
            pick_btn.pack(side="left", padx=(8, 0))

            if same_as_primary_var is not None:
                tk.Checkbutton(
                    r,
                    text="Same as primaryColor",
                    variable=same_as_primary_var,
                    bg=C["card"],
                    fg=C["text"],
                    selectcolor=C["surface"],
                    activebackground=C["card"],
                    activeforeground=C["text"],
                    font=F(8),
                ).pack(side="left", padx=(12, 0))
            else:
                tk.Label(
                    r,
                    text=f"Default: {default_hex}",
                    bg=C["card"],
                    fg=C["subtle"],
                    font=F(8),
                ).pack(side="left", padx=(12, 0))

            def sync_row(*_args):
                if not swatch.winfo_exists():
                    return
                if same_as_primary_var is not None and same_as_primary_var.get():
                    effective = normalize_hex_color(sv["primaryColor"].get())
                    if HEX_COLOR_RE.match(effective):
                        swatch.configure(bg=effective)
                    ent.configure(state="disabled")
                    pick_btn.set_enabled(False)
                    swatch.unbind("<Button-1>")
                else:
                    ent.configure(state="normal")
                    pick_btn.set_enabled(True)
                    swatch.bind("<Button-1>", lambda _e: pick_color(var))
                    val = normalize_hex_color(var.get())
                    swatch.configure(bg=val if HEX_COLOR_RE.match(val) else C["surface"])

            var.trace_add("write", sync_row)
            if same_as_primary_var is not None:
                same_as_primary_var.trace_add("write", sync_row)
                sv["primaryColor"].trace_add("write", sync_row)
            color_refresh_callbacks.append(sync_row)
            sync_row()

        add_primary_color_row(
            "primaryColor *", sv["primaryColor"], BRAND_DEFAULTS["primaryColor"]
        )
        add_primary_color_row(
            "primaryLightColor",
            sv["primaryLightColor"],
            BRAND_DEFAULTS["primaryColor"],
            same_as_primary_var=bv["primaryLightSame"],
        )
        add_primary_color_row(
            "primaryDarkColor *",
            sv["primaryDarkColor"],
            BRAND_DEFAULTS["primaryDarkColor"],
        )

        tk.Frame(theme_card, bg=C["border"], height=1).pack(fill="x", pady=(8, 6))

        def add_on_primary_row(label, var, auto_var, bg_getter):
            r = tk.Frame(theme_card, bg=C["card"])
            r.pack(fill="x", pady=4)
            tk.Label(
                r, text=label, width=26, anchor="w", bg=C["card"], fg=C["muted"], font=F(9)
            ).pack(side="left")

            swatch = tk.Frame(
                r,
                width=26,
                height=24,
                bg="#FFFFFF",
                highlightthickness=1,
                highlightbackground=C["border_strong"],
            )
            swatch.pack(side="left", padx=(0, 8))
            swatch.pack_propagate(False)

            ent = make_entry(r, var, width=12)
            ent.pack(side="left", ipady=4)

            pick_btn = FlatButton(
                r,
                text="Pick",
                command=lambda: pick_color(var),
                kind="secondary",
                padx=10,
                pady=3,
            )
            pick_btn.pack(side="left", padx=(8, 0))

            tk.Checkbutton(
                r,
                text="Auto (WCAG contrast)",
                variable=auto_var,
                bg=C["card"],
                fg=C["text"],
                selectcolor=C["surface"],
                activebackground=C["card"],
                activeforeground=C["text"],
                font=F(8),
            ).pack(side="left", padx=(12, 0))

            preview_lbl = tk.Label(
                r, text="", bg=C["card"], fg=C["subtle"], font=F(8, family=MONO_FONT)
            )
            preview_lbl.pack(side="left", padx=(6, 0))

            def sync_on(*_args):
                if not swatch.winfo_exists():
                    return
                if auto_var.get():
                    computed = contrast_on_hex(bg_getter())
                    swatch.configure(bg=computed, cursor="arrow")
                    swatch.unbind("<Button-1>")
                    ent.configure(state="disabled")
                    pick_btn.set_enabled(False)
                    preview_lbl.configure(text=f"→ {computed}")
                else:
                    ent.configure(state="normal")
                    pick_btn.set_enabled(True)
                    val = normalize_hex_color(var.get())
                    swatch.configure(
                        bg=val if HEX_COLOR_RE.match(val) else C["surface"],
                        cursor="hand2",
                    )
                    swatch.bind("<Button-1>", lambda _e: pick_color(var))
                    preview_lbl.configure(text="(manual override)")

            var.trace_add("write", sync_on)
            auto_var.trace_add("write", sync_on)
            sv["primaryColor"].trace_add("write", sync_on)
            sv["primaryLightColor"].trace_add("write", sync_on)
            sv["primaryDarkColor"].trace_add("write", sync_on)
            bv["primaryLightSame"].trace_add("write", sync_on)
            color_refresh_callbacks.append(sync_on)
            sync_on()

        add_on_primary_row(
            "onPrimaryColor",
            sv["onPrimaryColor"],
            bv["onPrimaryAuto"],
            lambda: sv["primaryColor"].get(),
        )
        add_on_primary_row(
            "onPrimaryLightColor",
            sv["onPrimaryLightColor"],
            bv["onPrimaryLightAuto"],
            lambda: (
                sv["primaryColor"].get()
                if bv["primaryLightSame"].get()
                else sv["primaryLightColor"].get()
            ),
        )
        add_on_primary_row(
            "onPrimaryDarkColor",
            sv["onPrimaryDarkColor"],
            bv["onPrimaryDarkAuto"],
            lambda: sv["primaryDarkColor"].get(),
        )

        # ── Card 5: Default Server Presets ────────────────────────────────────
        srv_card = self._make_card(inner, "Default Server Presets (defaultServers)")
        srv_top = tk.Frame(srv_card, bg=C["card"])
        srv_top.pack(fill="x", pady=(0, 8))
        tk.Label(
            srv_top,
            text="Preset servers offered in Server Settings and used as fallback when no custom server is saved.",
            bg=C["card"],
            fg=C["subtle"],
            font=F(8),
        ).pack(side="left")

        srv_list_frame = tk.Frame(srv_card, bg=C["card"])
        srv_list_frame.pack(fill="x")

        def render_servers():
            for w in srv_list_frame.winfo_children():
                w.destroy()
            if not servers:
                tk.Label(
                    srv_list_frame,
                    text="No default server presets configured (manual server setup only).",
                    bg=C["card"],
                    fg=C["subtle"],
                    font=F(9),
                    pady=6,
                ).pack(anchor="w")
                return

            for idx, srv in enumerate(servers):
                row_box = tk.Frame(
                    srv_list_frame,
                    bg=C["surface"],
                    highlightthickness=1,
                    highlightbackground=C["border"],
                    padx=10,
                    pady=8,
                )
                row_box.pack(fill="x", pady=3)

                left = tk.Frame(row_box, bg=C["surface"])
                left.pack(side="left", fill="x", expand=True)

                line1 = tk.Frame(left, bg=C["surface"])
                line1.pack(anchor="w")
                tk.Label(
                    line1,
                    text=f"{srv['name']}  ({srv['id']})",
                    bg=C["surface"],
                    fg=C["text"],
                    font=F(9, "bold"),
                ).pack(side="left")
                if srv.get("isDefault"):
                    Pill(line1, "DEFAULT", bg=C["success_bg"], fg=C["success"]).pack(
                        side="left", padx=(8, 0)
                    )
                if srv.get("isSecure"):
                    Pill(line1, "HTTPS", bg=C["info_bg"], fg=C["info"]).pack(
                        side="left", padx=(6, 0)
                    )
                else:
                    Pill(line1, "HTTP", bg=C["card"], fg=C["muted"]).pack(
                        side="left", padx=(6, 0)
                    )
                if srv.get("isDebugOnly"):
                    Pill(line1, "DEBUG ONLY", bg=C["warning_bg"], fg=C["warning"]).pack(
                        side="left", padx=(6, 0)
                    )

                tk.Label(
                    left,
                    text=srv["address"],
                    bg=C["surface"],
                    fg=C["muted"],
                    font=F(8, family=MONO_FONT),
                ).pack(anchor="w", pady=(2, 0))
                if srv.get("appcastUrl"):
                    tk.Label(
                        left,
                        text=f"appcastUrl: {srv['appcastUrl']}",
                        bg=C["surface"],
                        fg=C["subtle"],
                        font=F(8, family=MONO_FONT),
                    ).pack(anchor="w")

                btns = tk.Frame(row_box, bg=C["surface"])
                btns.pack(side="right")

                if idx > 0:
                    FlatButton(
                        btns,
                        text="↑",
                        command=lambda i=idx: move_server(i, -1),
                        kind="secondary",
                        padx=7,
                        pady=3,
                    ).pack(side="left", padx=(0, 4))
                if idx < len(servers) - 1:
                    FlatButton(
                        btns,
                        text="↓",
                        command=lambda i=idx: move_server(i, 1),
                        kind="secondary",
                        padx=7,
                        pady=3,
                    ).pack(side="left", padx=(0, 4))
                FlatButton(
                    btns,
                    text="Edit",
                    command=lambda i=idx: edit_server(i),
                    kind="secondary",
                    padx=9,
                    pady=3,
                ).pack(side="left", padx=(0, 4))
                FlatButton(
                    btns,
                    text="Delete",
                    command=lambda i=idx: delete_server(i),
                    kind="danger",
                    padx=9,
                    pady=3,
                ).pack(side="left")

        def apply_default_uniqueness(edited_idx):
            if servers[edited_idx].get("isDefault"):
                for i, s in enumerate(servers):
                    if i != edited_idx:
                        s["isDefault"] = False

        def add_server():
            dlg = ServerPresetDialog(self)
            if dlg.result:
                servers.append(dlg.result)
                apply_default_uniqueness(len(servers) - 1)
                mark_dirty()
                render_servers()

        def edit_server(idx):
            dlg = ServerPresetDialog(self, preset=servers[idx])
            if dlg.result:
                servers[idx] = dlg.result
                apply_default_uniqueness(idx)
                mark_dirty()
                render_servers()

        def delete_server(idx):
            servers.pop(idx)
            mark_dirty()
            render_servers()

        def move_server(idx, delta):
            target = idx + delta
            if 0 <= target < len(servers):
                servers[idx], servers[target] = servers[target], servers[idx]
                mark_dirty()
                render_servers()

        FlatButton(
            srv_top,
            text="+ Add Server Preset",
            command=add_server,
            kind="secondary",
            padx=10,
            pady=4,
        ).pack(side="right")
        render_servers()

        # ── Card 6: Windows Auto-Update ───────────────────────────────────────
        upd_card = self._make_card(inner, "Windows Auto-Update (Appcast + ECDSA P-256)")
        upd_checks = tk.Frame(upd_card, bg=C["card"])
        upd_checks.pack(fill="x", pady=(0, 8))
        for text, var in (
            ("Enable Auto-Update (useAppUpdate)", bv["useAppUpdate"]),
            (
                "Enable Auto-Update in Debug Mode (enableAppUpdateInDebug)",
                bv["enableAppUpdateInDebug"],
            ),
        ):
            tk.Checkbutton(
                upd_checks,
                text=text,
                variable=var,
                bg=C["card"],
                fg=C["text"],
                selectcolor=C["surface"],
                activebackground=C["card"],
                activeforeground=C["text"],
                font=F(9),
            ).pack(side="left", padx=(0, 18))

        add_text_row(
            upd_card,
            "appcastUrl",
            sv["appcastUrl"],
            hint="Optional explicit appcast.xml URL (leave blank to derive from server origin or null).",
        )
        add_text_row(
            upd_card,
            "windowsUpdatePublicKeyAsset",
            sv["windowsUpdatePublicKeyAsset"],
            hint=f"Default: '{BRAND_DEFAULTS['windowsUpdatePublicKeyAsset']}'",
        )

        # Done initializing — trace callbacks will now mark dirty on user edits
        self._config_editor_state["initializing"] = False

    def _collect_properties_form(self):
        st = self._config_editor_state
        sv = st["sv"]
        bv = st["bv"]
        primary = normalize_hex_color(sv["primaryColor"].get())
        primary_light = (
            ""
            if bv["primaryLightSame"].get()
            else normalize_hex_color(sv["primaryLightColor"].get())
        )
        primary_dark = normalize_hex_color(sv["primaryDarkColor"].get())
        return {
            "brandId": st["brandId"],
            "className": st["className"],
            "docComment": st["docComment"],
            "appName": sv["appName"].get().strip(),
            "securitiesCode": sv["securitiesCode"].get().strip(),
            "securitiesName": sv["securitiesName"].get().strip(),
            "execName": sv["execName"].get().strip(),
            "bundleId": sv["bundleId"].get().strip(),
            "innoSetupAppId": sv["innoSetupAppId"].get().strip(),
            "imageCompanyLogo": sv["imageCompanyLogo"].get().strip(),
            "imageLoginIllustration": sv["imageLoginIllustration"].get().strip(),
            "loginTitle": sv["loginTitle"].get().strip(),
            "loginSubtitle": sv["loginSubtitle"].get().strip(),
            "primaryColor": primary,
            "primaryLightColor": primary_light,
            "primaryDarkColor": primary_dark,
            "onPrimaryColor": (
                ""
                if bv["onPrimaryAuto"].get()
                else normalize_hex_color(sv["onPrimaryColor"].get())
            ),
            "onPrimaryLightColor": (
                ""
                if bv["onPrimaryLightAuto"].get()
                else normalize_hex_color(sv["onPrimaryLightColor"].get())
            ),
            "onPrimaryDarkColor": (
                ""
                if bv["onPrimaryDarkAuto"].get()
                else normalize_hex_color(sv["onPrimaryDarkColor"].get())
            ),
            "useAppUpdate": bool(bv["useAppUpdate"].get()),
            "enableAppUpdateInDebug": bool(bv["enableAppUpdateInDebug"].get()),
            "appcastUrl": sv["appcastUrl"].get().strip(),
            "windowsUpdatePublicKeyAsset": sv["windowsUpdatePublicKeyAsset"]
            .get()
            .strip(),
            "defaultServers": [dict(s) for s in st["servers"]],
        }

    def _revert_properties_form(self):
        if self._config_dirty and not messagebox.askyesno(
            "Revert Changes",
            "Discard all unsaved changes and reload from disk?",
            parent=self,
        ):
            return
        self._config_dirty = False
        self._render_content()

    def _save_properties_form(self):
        st = self._config_editor_state
        if not st:
            return False
        brand_id = st["brandId"]
        data = self._collect_properties_form()
        errors = validate_brand_config(data)
        if errors:
            messagebox.showerror(
                "Invalid Brand Configuration",
                "Please fix the following errors before saving:\n\n"
                + "\n".join(f"• {e}" for e in errors),
                parent=self,
            )
            return False

        target_path = os.path.join(CONFIGS_DIR, f"{brand_id}_config.dart")
        try:
            save_brand_config_file(target_path, data)
        except Exception as exc:
            messagebox.showerror(
                "Save Failed",
                f"Could not write {target_path}:\n{exc}",
                parent=self,
            )
            return False

        self._config_dirty = False
        self._log_queue.put(
            f"\n[Saved lib/app_config/configs/{brand_id}_config.dart]\n"
        )
        self._select_brand(brand_id, force=True)

        commands = [["validate", brand_id]]
        if brand_id == self._active_brand:
            commands.append(["apply", brand_id])
        self._run_cli_sequence(commands, refresh_after=True)
        return True

    # ------------------------------------------------------------------- Console
    def _build_console(self, parent):
        wrap = tk.Frame(
            parent,
            bg=C["console_bg"],
            height=190,
            highlightthickness=1,
            highlightbackground=C["border"],
        )
        wrap.pack(fill="x", side="bottom")
        wrap.pack_propagate(False)

        bar = tk.Frame(wrap, bg=C["surface"])
        bar.pack(fill="x")
        tk.Label(
            bar, text="Output Console", bg=C["surface"], fg=C["muted"], font=F(8, "bold")
        ).pack(side="left", padx=12, pady=5)
        self._status_lbl = tk.Label(
            bar, text="Idle", bg=C["surface"], fg=C["subtle"], font=F(8)
        )
        self._status_lbl.pack(side="left", padx=8)
        FlatButton(
            bar,
            text="Clear",
            command=self._clear_console,
            kind="secondary",
            padx=8,
            pady=2,
        ).pack(side="right", padx=8, pady=3)

        self._console = tk.Text(
            wrap,
            bg=C["console_bg"],
            fg=C["text"],
            font=F(8, family=MONO_FONT),
            relief="flat",
            state="disabled",
            padx=10,
            pady=6,
        )
        self._console.pack(fill="both", expand=True)

    def _append_log(self, text):
        self._console.configure(state="normal")
        self._console.insert("end", text)
        self._console.see("end")
        self._console.configure(state="disabled")

    def _clear_console(self):
        self._console.configure(state="normal")
        self._console.delete("1.0", "end")
        self._console.configure(state="disabled")

    def _run_cli(self, cli_args, refresh_after=False):
        self._run_cli_sequence([cli_args], refresh_after=refresh_after)

    def _run_cli_sequence(self, commands, refresh_after=False):
        if self._running_proc is not None and self._running_proc.poll() is None:
            messagebox.showwarning(
                "Process Running",
                "Another command is still running. Wait for it to finish or click Stop Process.",
            )
            return

        dart_bin = resolve_dart_bin()
        self._status_lbl.configure(text="Running...", fg=C["accent"])

        def worker():
            try:
                for cli_args in commands:
                    cmd = [dart_bin, DART_CLI] + cli_args
                    self._log_queue.put(
                        f"\n$ dart app_config/app_config.dart {' '.join(cli_args)}\n"
                    )
                    proc = subprocess.Popen(
                        cmd,
                        cwd=WORKSPACE_ROOT,
                        stdout=subprocess.PIPE,
                        stderr=subprocess.STDOUT,
                        text=True,
                        encoding="utf-8",
                        errors="replace",
                        creationflags=0x08000000 if IS_WIN else 0,
                    )
                    self._running_proc = proc
                    for line in proc.stdout:
                        self._log_queue.put(line)
                    rc = proc.wait()
                    self._log_queue.put(f"\n[Process exited with code {rc}]\n")
                    if rc != 0:
                        break
            except Exception as exc:
                self._log_queue.put(f"\n[Error executing command: {exc}]\n")
            finally:
                self._running_proc = None
                self.after(
                    0,
                    lambda: self._status_lbl.configure(text="Idle", fg=C["subtle"]),
                )
                if refresh_after:
                    self.after(
                        0, lambda: self._select_brand(self._selected_brand, force=True)
                    )

        threading.Thread(target=worker, daemon=True).start()

    def _stop_running(self):
        if self._running_proc is not None and self._running_proc.poll() is None:
            self._running_proc.terminate()
            self._log_queue.put("\n[Process terminated by user]\n")

    def _poll_logs(self):
        try:
            while True:
                chunk = self._log_queue.get_nowait()
                self._append_log(chunk)
        except queue.Empty:
            pass
        self.after(80, self._poll_logs)


if __name__ == "__main__":
    app = BrandManagerGUI()
    app.mainloop()
