#!/usr/bin/env python3
"""
Parser, validator, and canonical Dart generator for CS Admin brand configs
(`lib/app_config/configs/<brandId>_config.dart`).

Zero external dependencies (Python standard library only).
"""

import os
import re
import uuid
from urllib.parse import urlparse

BRAND_DEFAULTS = {
    "appName": "CS Admin",
    "execName": "cs_admin.exe",
    "imageCompanyLogo": "assets/images/launcher_logo.png",
    "imageLoginIllustration": "assets/images/login_illustration.png",
    "loginTitle": "Login Screen",
    "loginSubtitle": "Enter your credentials to continue.",
    "primaryColor": "#06B6D4",
    "primaryLightColor": "",  # empty => inherits primaryColor
    "primaryDarkColor": "#22D3EE",
    "onPrimaryColor": "",  # empty => BrandConfig.contrastOn(primaryColor)
    "onPrimaryLightColor": "",  # empty => BrandConfig.contrastOn(primaryLightColor)
    "onPrimaryDarkColor": "",  # empty => BrandConfig.contrastOn(primaryDarkColor)
    "useAppUpdate": False,
    "enableAppUpdateInDebug": False,
    "appcastUrl": "",  # empty => null
    "windowsUpdatePublicKeyAsset": "assets/update/windows_update_pub.pem",
}

HEX_COLOR_RE = re.compile(r"^#[0-9A-Fa-f]{6}$")
BUNDLE_ID_RE = re.compile(r"^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$")
INNO_GUID_RE = re.compile(
    r"^\{\{[A-Fa-f0-9]{8}-[A-Fa-f0-9]{4}-[A-Fa-f0-9]{4}-[A-Fa-f0-9]{4}-[A-Fa-f0-9]{12}\}$"
)
ILLEGAL_FILENAME_RE = re.compile(r'[\\/:*?"<>|]')


def generate_inno_guid():
    """Generate a new Inno Setup escaped GUID: `{{XXXXXXXX-...}`."""
    return "{{" + str(uuid.uuid4()).upper() + "}"


def normalize_hex_color(value):
    """Normalize a `#RRGGBB` or `RRGGBB` string to uppercase `#RRGGBB`."""
    raw = (value or "").strip()
    if not raw:
        return ""
    if not raw.startswith("#"):
        raw = "#" + raw
    return raw.upper()


def _srgb_channel(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4


def _relative_luminance(hex_color):
    norm = normalize_hex_color(hex_color)
    if not HEX_COLOR_RE.match(norm):
        return 0.5
    r = int(norm[1:3], 16)
    g = int(norm[3:5], 16)
    b = int(norm[5:7], 16)
    return (
        0.2126 * _srgb_channel(r)
        + 0.7152 * _srgb_channel(g)
        + 0.0722 * _srgb_channel(b)
    )


def contrast_on_hex(background_hex, light="#FFFFFF", dark="#04232B"):
    """Mirror `BrandConfig.contrastOn` WCAG contrast ratio selection."""
    bg_lum = _relative_luminance(background_hex)
    light_ratio = (_relative_luminance(light) + 0.05) / (bg_lum + 0.05)
    dark_ratio = (bg_lum + 0.05) / (_relative_luminance(dark) + 0.05)
    return light if light_ratio >= dark_ratio else dark


def _strip_dart_comments(source):
    """Remove `//` line comments and `/* */` block comments outside strings."""
    out = []
    i = 0
    n = len(source)
    in_str = None
    while i < n:
        ch = source[i]
        if in_str:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(source[i + 1])
                i += 2
                continue
            if ch == in_str:
                in_str = None
            i += 1
            continue

        if ch in ("'", '"'):
            in_str = ch
            out.append(ch)
            i += 1
            continue

        if ch == "/" and i + 1 < n and source[i + 1] == "/":
            i += 2
            while i < n and source[i] != "\n":
                i += 1
            continue

        if ch == "/" and i + 1 < n and source[i + 1] == "*":
            i += 2
            while i + 1 < n and not (source[i] == "*" and source[i + 1] == "/"):
                i += 1
            i += 2
            continue

        out.append(ch)
        i += 1
    return "".join(out)


def _unescape_dart_string(raw, quote):
    result = raw.replace(r"\\", "\\")
    if quote == "'":
        result = result.replace(r"\'", "'")
    else:
        result = result.replace(r'\"', '"')
    result = result.replace(r"\$", "$")
    return result


def _escape_dart_string(value):
    escaped = (
        (value or "")
        .replace("\\", r"\\")
        .replace("'", r"\'")
        .replace("$", r"\$")
    )
    return f"'{escaped}'"


def _extract_string_getter(code, getter, default=""):
    pattern = re.compile(
        rf"\b{re.escape(getter)}\s*=>\s*(?P<q>['\"])(?P<val>(?:\\.|(?!(?P=q)).)*)(?P=q)\s*;",
        re.DOTALL,
    )
    m = pattern.search(code)
    if not m:
        return default
    return _unescape_dart_string(m.group("val"), m.group("q"))


def _extract_bool_getter(code, getter, default=False):
    m = re.search(rf"\b{re.escape(getter)}\s*=>\s*(true|false)\s*;", code)
    if not m:
        return default
    return m.group(1) == "true"


def _extract_color_getter(code, getter, default=""):
    m = re.search(
        rf"\b{re.escape(getter)}\s*=>\s*(?:const\s+)?Color\(\s*0x[0-9A-Fa-f]{{2}}([0-9A-Fa-f]{{6}})\s*\)\s*;",
        code,
    )
    if not m:
        return default
    return f"#{m.group(1).upper()}"


def _extract_balanced(text, open_index, open_ch, close_ch):
    depth = 0
    in_str = None
    i = open_index
    n = len(text)
    while i < n:
        ch = text[i]
        if in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == in_str:
                in_str = None
            i += 1
            continue
        if ch in ("'", '"'):
            in_str = ch
        elif ch == open_ch:
            depth += 1
        elif ch == close_ch:
            depth -= 1
            if depth == 0:
                return text[open_index + 1 : i], i + 1
        i += 1
    return None, open_index


def _extract_named_string(body, field, default=""):
    pattern = re.compile(
        rf"\b{re.escape(field)}\s*:\s*(?P<q>['\"])(?P<val>(?:\\.|(?!(?P=q)).)*)(?P=q)",
        re.DOTALL,
    )
    m = pattern.search(body)
    if not m:
        return default
    return _unescape_dart_string(m.group("val"), m.group("q"))


def _extract_named_bool(body, field, default=False):
    m = re.search(rf"\b{re.escape(field)}\s*:\s*(true|false)\b", body)
    if not m:
        return default
    return m.group(1) == "true"


def _extract_default_servers(code):
    m = re.search(r"\bdefaultServers\s*=>\s*(?:const\s*)?\[", code)
    if not m:
        return []
    bracket_idx = code.find("[", m.start())
    if bracket_idx == -1:
        return []
    list_body, _ = _extract_balanced(code, bracket_idx, "[", "]")
    if not list_body:
        return []

    servers = []
    pos = 0
    while True:
        pm = re.search(r"\bBrandServerPreset\s*\(", list_body[pos:])
        if not pm:
            break
        paren_idx = pos + pm.end() - 1
        args_body, next_pos = _extract_balanced(list_body, paren_idx, "(", ")")
        if args_body is None:
            break
        servers.append(
            {
                "id": _extract_named_string(args_body, "id", ""),
                "name": _extract_named_string(args_body, "name", ""),
                "address": _extract_named_string(args_body, "address", ""),
                "isSecure": _extract_named_bool(args_body, "isSecure", False),
                "isDefault": _extract_named_bool(args_body, "isDefault", False),
                "isDebugOnly": _extract_named_bool(args_body, "isDebugOnly", False),
                "appcastUrl": _extract_named_string(args_body, "appcastUrl", ""),
            }
        )
        pos = next_pos
    return servers


def _default_class_name(brand_id):
    parts = [p for p in re.split(r"[^A-Za-z0-9]+", brand_id) if p]
    return "".join(p[:1].upper() + p[1:] for p in parts) + "Config"


def parse_brand_config_file(path, brand_id):
    """Parse all `BrandConfig` fields from `<brandId>_config.dart`."""
    data = {
        "brandId": brand_id,
        "className": _default_class_name(brand_id),
        "docComment": f"/// {brand_id.capitalize()} CS Admin brand configuration.",
        "appName": BRAND_DEFAULTS["appName"],
        "securitiesCode": "",
        "securitiesName": "",
        "execName": BRAND_DEFAULTS["execName"],
        "bundleId": "",
        "innoSetupAppId": "",
        "imageCompanyLogo": BRAND_DEFAULTS["imageCompanyLogo"],
        "imageLoginIllustration": BRAND_DEFAULTS["imageLoginIllustration"],
        "loginTitle": BRAND_DEFAULTS["loginTitle"],
        "loginSubtitle": BRAND_DEFAULTS["loginSubtitle"],
        "primaryColor": BRAND_DEFAULTS["primaryColor"],
        "primaryLightColor": "",
        "primaryDarkColor": BRAND_DEFAULTS["primaryDarkColor"],
        "onPrimaryColor": "",
        "onPrimaryLightColor": "",
        "onPrimaryDarkColor": "",
        "useAppUpdate": BRAND_DEFAULTS["useAppUpdate"],
        "enableAppUpdateInDebug": BRAND_DEFAULTS["enableAppUpdateInDebug"],
        "appcastUrl": "",
        "windowsUpdatePublicKeyAsset": BRAND_DEFAULTS["windowsUpdatePublicKeyAsset"],
        "defaultServers": [],
    }
    if not os.path.exists(path):
        return data

    with open(path, "r", encoding="utf-8") as fh:
        raw = fh.read()

    # Preserve leading doc comment right above `class ... extends BrandConfig`
    doc_match = re.search(
        r"((?:^[ \t]*///.*\r?\n)+)^[ \t]*class\s+([A-Za-z0-9_]+)\s+extends\s+BrandConfig",
        raw,
        re.MULTILINE,
    )
    if doc_match:
        data["docComment"] = doc_match.group(1).strip()
        data["className"] = doc_match.group(2)
    else:
        cls_match = re.search(
            r"class\s+([A-Za-z0-9_]+)\s+extends\s+BrandConfig", raw
        )
        if cls_match:
            data["className"] = cls_match.group(1)

    code = _strip_dart_comments(raw)

    data["brandId"] = _extract_string_getter(code, "brandId", brand_id)
    data["appName"] = _extract_string_getter(code, "appName", BRAND_DEFAULTS["appName"])
    data["securitiesCode"] = _extract_string_getter(code, "securitiesCode", "")
    data["securitiesName"] = _extract_string_getter(code, "securitiesName", "")
    data["execName"] = _extract_string_getter(
        code, "execName", BRAND_DEFAULTS["execName"]
    )
    data["bundleId"] = _extract_string_getter(code, "bundleId", "")
    data["innoSetupAppId"] = _extract_string_getter(code, "innoSetupAppId", "")

    data["imageCompanyLogo"] = _extract_string_getter(
        code, "imageCompanyLogo", BRAND_DEFAULTS["imageCompanyLogo"]
    )
    data["imageLoginIllustration"] = _extract_string_getter(
        code, "imageLoginIllustration", BRAND_DEFAULTS["imageLoginIllustration"]
    )
    data["loginTitle"] = _extract_string_getter(
        code, "loginTitle", BRAND_DEFAULTS["loginTitle"]
    )
    data["loginSubtitle"] = _extract_string_getter(
        code, "loginSubtitle", BRAND_DEFAULTS["loginSubtitle"]
    )

    data["primaryColor"] = _extract_color_getter(
        code, "primaryColor", BRAND_DEFAULTS["primaryColor"]
    )
    parsed_light = _extract_color_getter(code, "primaryLightColor", "")
    data["primaryLightColor"] = (
        "" if parsed_light == data["primaryColor"] else parsed_light
    )
    data["primaryDarkColor"] = _extract_color_getter(
        code, "primaryDarkColor", BRAND_DEFAULTS["primaryDarkColor"]
    )
    data["onPrimaryColor"] = _extract_color_getter(code, "onPrimaryColor", "")
    data["onPrimaryLightColor"] = _extract_color_getter(
        code, "onPrimaryLightColor", ""
    )
    data["onPrimaryDarkColor"] = _extract_color_getter(code, "onPrimaryDarkColor", "")

    data["useAppUpdate"] = _extract_bool_getter(code, "useAppUpdate", False)
    data["enableAppUpdateInDebug"] = _extract_bool_getter(
        code, "enableAppUpdateInDebug", False
    )
    data["appcastUrl"] = _extract_string_getter(code, "appcastUrl", "")
    data["windowsUpdatePublicKeyAsset"] = _extract_string_getter(
        code,
        "windowsUpdatePublicKeyAsset",
        BRAND_DEFAULTS["windowsUpdatePublicKeyAsset"],
    )
    data["defaultServers"] = _extract_default_servers(code)
    return data


def _is_valid_http_url(url):
    parsed = urlparse((url or "").strip())
    return parsed.scheme in ("http", "https") and bool(parsed.netloc)


def validate_brand_config(data):
    """Validate editable brand config data. Returns a list of error strings."""
    errors = []

    if not (data.get("appName") or "").strip():
        errors.append("appName cannot be empty.")
    if not (data.get("securitiesCode") or "").strip():
        errors.append("securitiesCode cannot be empty.")
    if not (data.get("securitiesName") or "").strip():
        errors.append("securitiesName cannot be empty.")

    exec_name = (data.get("execName") or "").strip()
    if not exec_name:
        errors.append("execName cannot be empty.")
    elif ILLEGAL_FILENAME_RE.search(exec_name):
        errors.append(f"execName '{exec_name}' contains illegal filename characters.")

    bundle_id = (data.get("bundleId") or "").strip()
    if not bundle_id:
        errors.append("bundleId cannot be empty.")
    elif not BUNDLE_ID_RE.match(bundle_id):
        errors.append(
            f"bundleId '{bundle_id}' must be reverse-DNS format (e.g. com.company.csadmin)."
        )

    inno_id = (data.get("innoSetupAppId") or "").strip()
    if not inno_id:
        errors.append("innoSetupAppId cannot be empty.")
    elif not INNO_GUID_RE.match(inno_id):
        errors.append(
            "innoSetupAppId must match '{{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}'."
        )

    for path_key in (
        "imageCompanyLogo",
        "imageLoginIllustration",
        "windowsUpdatePublicKeyAsset",
    ):
        if not (data.get(path_key) or "").strip():
            errors.append(f"{path_key} cannot be empty.")

    for color_key, required in (
        ("primaryColor", True),
        ("primaryLightColor", False),
        ("primaryDarkColor", True),
        ("onPrimaryColor", False),
        ("onPrimaryLightColor", False),
        ("onPrimaryDarkColor", False),
    ):
        val = normalize_hex_color(data.get(color_key, ""))
        if not val:
            if required:
                errors.append(f"{color_key} cannot be empty.")
        elif not HEX_COLOR_RE.match(val):
            errors.append(f"{color_key} '{val}' must be a valid hex color (#RRGGBB).")

    appcast_url = (data.get("appcastUrl") or "").strip()
    if appcast_url and not _is_valid_http_url(appcast_url):
        errors.append(f"appcastUrl '{appcast_url}' must be a valid http(s) URL.")

    servers = data.get("defaultServers") or []
    seen_ids = set()
    for idx, srv in enumerate(servers, start=1):
        sid = (srv.get("id") or "").strip()
        sname = (srv.get("name") or "").strip()
        saddr = (srv.get("address") or "").strip()
        sappcast = (srv.get("appcastUrl") or "").strip()
        if not sid:
            errors.append(f"Server preset #{idx}: id cannot be empty.")
        elif sid.lower() in seen_ids:
            errors.append(f"Server preset #{idx}: duplicate id '{sid}'.")
        else:
            seen_ids.add(sid.lower())
        if not sname:
            errors.append(f"Server preset #{idx}: name cannot be empty.")
        if not saddr:
            errors.append(f"Server preset #{idx}: address cannot be empty.")
        if sappcast and not _is_valid_http_url(sappcast):
            errors.append(
                f"Server preset #{idx}: appcastUrl '{sappcast}' must be a valid http(s) URL."
            )

    if data.get("useAppUpdate") and not appcast_url and not servers:
        errors.append(
            "useAppUpdate is enabled, so either appcastUrl or at least one default server preset is required."
        )

    return errors


def _dart_color(hex_color):
    norm = normalize_hex_color(hex_color)
    return f"const Color(0xFF{norm[1:]})"


def render_brand_config_dart(data):
    """Generate clean, canonical Dart code for `lib/app_config/configs/<brandId>_config.dart`."""
    brand_id = data["brandId"].strip()
    class_name = (data.get("className") or "").strip() or _default_class_name(brand_id)
    doc_comment = (data.get("docComment") or "").strip()

    primary = normalize_hex_color(
        data.get("primaryColor") or BRAND_DEFAULTS["primaryColor"]
    )
    primary_light = normalize_hex_color(data.get("primaryLightColor") or "")
    primary_dark = normalize_hex_color(
        data.get("primaryDarkColor") or BRAND_DEFAULTS["primaryDarkColor"]
    )
    on_primary = normalize_hex_color(data.get("onPrimaryColor") or "")
    on_primary_light = normalize_hex_color(data.get("onPrimaryLightColor") or "")
    on_primary_dark = normalize_hex_color(data.get("onPrimaryDarkColor") or "")

    emit_primary = primary != BRAND_DEFAULTS["primaryColor"]
    emit_primary_light = bool(primary_light) and primary_light != primary
    emit_primary_dark = primary_dark != BRAND_DEFAULTS["primaryDarkColor"]
    emit_on_primary = bool(on_primary)
    emit_on_primary_light = bool(on_primary_light)
    emit_on_primary_dark = bool(on_primary_dark)

    needs_material = any(
        [
            emit_primary,
            emit_primary_light,
            emit_primary_dark,
            emit_on_primary,
            emit_on_primary_light,
            emit_on_primary_dark,
        ]
    )

    lines = []
    if needs_material:
        lines.append("import 'package:flutter/material.dart';")
        lines.append("")
    lines.append("import '../brand_config.dart';")
    lines.append("")
    if doc_comment:
        lines.extend(doc_comment.splitlines())
    lines.append(f"class {class_name} extends BrandConfig {{")

    def add_getter(signature, expr):
        lines.append("  @override")
        lines.append(f"  {signature} => {expr};")
        lines.append("")

    # Core identity & binary (always emitted)
    add_getter("String get brandId", _escape_dart_string(brand_id))
    add_getter("String get appName", _escape_dart_string(data["appName"].strip()))
    add_getter(
        "String get securitiesCode",
        _escape_dart_string(data["securitiesCode"].strip()),
    )
    add_getter(
        "String get securitiesName",
        _escape_dart_string(data["securitiesName"].strip()),
    )
    add_getter("String get execName", _escape_dart_string(data["execName"].strip()))
    add_getter("String get bundleId", _escape_dart_string(data["bundleId"].strip()))
    add_getter(
        "String get innoSetupAppId",
        _escape_dart_string(data["innoSetupAppId"].strip()),
    )

    # Optional visual asset paths
    logo_path = (data.get("imageCompanyLogo") or "").strip()
    if logo_path and logo_path != BRAND_DEFAULTS["imageCompanyLogo"]:
        add_getter("String get imageCompanyLogo", _escape_dart_string(logo_path))

    illus_path = (data.get("imageLoginIllustration") or "").strip()
    if illus_path and illus_path != BRAND_DEFAULTS["imageLoginIllustration"]:
        add_getter("String get imageLoginIllustration", _escape_dart_string(illus_path))

    # Optional login screen texts
    login_title = (data.get("loginTitle") or "").strip()
    if login_title and login_title != BRAND_DEFAULTS["loginTitle"]:
        add_getter("String get loginTitle", _escape_dart_string(login_title))

    login_subtitle = (data.get("loginSubtitle") or "").strip()
    if login_subtitle and login_subtitle != BRAND_DEFAULTS["loginSubtitle"]:
        add_getter("String get loginSubtitle", _escape_dart_string(login_subtitle))

    # Theme colors (only emitted when different from BrandConfig defaults)
    if emit_primary:
        add_getter("Color get primaryColor", _dart_color(primary))
    if emit_primary_light:
        add_getter("Color get primaryLightColor", _dart_color(primary_light))
    if emit_primary_dark:
        add_getter("Color get primaryDarkColor", _dart_color(primary_dark))
    if emit_on_primary:
        add_getter("Color get onPrimaryColor", _dart_color(on_primary))
    if emit_on_primary_light:
        add_getter("Color get onPrimaryLightColor", _dart_color(on_primary_light))
    if emit_on_primary_dark:
        add_getter("Color get onPrimaryDarkColor", _dart_color(on_primary_dark))

    # Auto-update
    use_update = bool(data.get("useAppUpdate"))
    add_getter("bool get useAppUpdate", "true" if use_update else "false")

    if bool(data.get("enableAppUpdateInDebug")):
        add_getter("bool get enableAppUpdateInDebug", "true")

    appcast_url = (data.get("appcastUrl") or "").strip()
    if appcast_url:
        add_getter("String? get appcastUrl", _escape_dart_string(appcast_url))

    pub_key_asset = (data.get("windowsUpdatePublicKeyAsset") or "").strip()
    if pub_key_asset and pub_key_asset != BRAND_DEFAULTS["windowsUpdatePublicKeyAsset"]:
        add_getter(
            "String get windowsUpdatePublicKeyAsset",
            _escape_dart_string(pub_key_asset),
        )

    # Default server presets (only emitted when non-empty)
    servers = data.get("defaultServers") or []
    if servers:
        lines.append("  @override")
        lines.append("  List<BrandServerPreset> get defaultServers => const [")
        for srv in servers:
            lines.append("    BrandServerPreset(")
            lines.append(f"      id: {_escape_dart_string(srv['id'].strip())},")
            lines.append(f"      name: {_escape_dart_string(srv['name'].strip())},")
            lines.append(
                f"      address: {_escape_dart_string(srv['address'].strip())},"
            )
            if srv.get("isSecure"):
                lines.append("      isSecure: true,")
            if srv.get("isDefault"):
                lines.append("      isDefault: true,")
            if srv.get("isDebugOnly"):
                lines.append("      isDebugOnly: true,")
            srv_appcast = (srv.get("appcastUrl") or "").strip()
            if srv_appcast:
                lines.append(
                    f"      appcastUrl: {_escape_dart_string(srv_appcast)},"
                )
            lines.append("    ),")
        lines.append("  ];")
        lines.append("")

    # Remove trailing blank line inside class body
    if lines and lines[-1] == "":
        lines.pop()
    lines.append("}")
    return "\n".join(lines) + "\n"


def save_brand_config_file(path, data):
    """Validate and write `<brandId>_config.dart`. Raises ValueError on validation error."""
    errors = validate_brand_config(data)
    if errors:
        raise ValueError("\n".join(f"• {e}" for e in errors))
    content = render_brand_config_dart(data)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(content)
    return content
