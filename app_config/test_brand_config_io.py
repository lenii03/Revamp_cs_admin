#!/usr/bin/env python3
"""Unit tests for `brand_config_io.py`."""

import os
import tempfile
import unittest

import brand_config_io as io_mod

WORKSPACE_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIGS_DIR = os.path.join(WORKSPACE_ROOT, "lib", "app_config", "configs")


class BrandConfigIoTest(unittest.TestCase):
    def test_parse_all_existing_brands_and_round_trip(self):
        for brand_id in ("danareksa", "evergreen", "harita", "rendezvous"):
            path = os.path.join(CONFIGS_DIR, f"{brand_id}_config.dart")
            parsed = io_mod.parse_brand_config_file(path, brand_id)
            self.assertEqual(parsed["brandId"], brand_id)
            self.assertEqual(io_mod.validate_brand_config(parsed), [])

            rendered = io_mod.render_brand_config_dart(parsed)
            with tempfile.TemporaryDirectory() as td:
                tmp_path = os.path.join(td, f"{brand_id}_config.dart")
                with open(tmp_path, "w", encoding="utf-8") as fh:
                    fh.write(rendered)
                reparsed = io_mod.parse_brand_config_file(tmp_path, brand_id)
            self.assertEqual(parsed, reparsed, f"Round-trip mismatch for {brand_id}")

    def test_evergreen_ignores_commented_colors_and_parses_server(self):
        path = os.path.join(CONFIGS_DIR, "evergreen_config.dart")
        parsed = io_mod.parse_brand_config_file(path, "evergreen")
        self.assertEqual(parsed["primaryLightColor"], "#007D9F")
        self.assertEqual(parsed["onPrimaryColor"], "")  # commented out in file
        self.assertTrue(parsed["useAppUpdate"])
        self.assertEqual(len(parsed["defaultServers"]), 1)
        srv = parsed["defaultServers"][0]
        self.assertEqual(srv["id"], "Primary")
        self.assertEqual(srv["address"], "greenvest.evergreensekuritas.co.id:29001/csAdmin")
        self.assertTrue(srv["isSecure"])
        self.assertTrue(srv["isDefault"])
        self.assertEqual(srv["appcastUrl"], "")  # commented out in file

    def test_rendezvous_ignores_commented_server_example(self):
        path = os.path.join(CONFIGS_DIR, "rendezvous_config.dart")
        parsed = io_mod.parse_brand_config_file(path, "rendezvous")
        self.assertEqual(parsed["defaultServers"], [])
        rendered = io_mod.render_brand_config_dart(parsed)
        self.assertNotIn("package:flutter/material.dart", rendered)

    def test_full_custom_overrides_round_trip(self):
        data = {
            "brandId": "custom_brand",
            "className": "CustomBrandConfig",
            "docComment": "/// Custom brand doc.",
            "appName": "Custom CS",
            "securitiesCode": "CB",
            "securitiesName": "PT Custom Sekuritas",
            "execName": "custom_cs.exe",
            "bundleId": "com.custom.csadmin",
            "innoSetupAppId": io_mod.generate_inno_guid(),
            "imageCompanyLogo": "assets/images/custom_logo.png",
            "imageLoginIllustration": "assets/images/custom_illus.png",
            "loginTitle": "Welcome Custom",
            "loginSubtitle": "Sign in to Custom's portal",
            "primaryColor": "#123456",
            "primaryLightColor": "#234567",
            "primaryDarkColor": "#345678",
            "onPrimaryColor": "#FFFFFF",
            "onPrimaryLightColor": "#F8FAFC",
            "onPrimaryDarkColor": "#020617",
            "useAppUpdate": True,
            "enableAppUpdateInDebug": True,
            "appcastUrl": "https://update.custom.co.id/appcast.xml",
            "windowsUpdatePublicKeyAsset": "assets/update/custom_pub.pem",
            "defaultServers": [
                {
                    "id": "primary",
                    "name": "Primary",
                    "address": "cs.custom.co.id:29001/csAdmin",
                    "isSecure": True,
                    "isDefault": True,
                    "isDebugOnly": False,
                    "appcastUrl": "https://cs.custom.co.id:29001/appcast/appcast.xml",
                },
                {
                    "id": "local",
                    "name": "Local Dev",
                    "address": "127.0.0.1:8080/csAdmin",
                    "isSecure": False,
                    "isDefault": False,
                    "isDebugOnly": True,
                    "appcastUrl": "",
                },
            ],
        }
        self.assertEqual(io_mod.validate_brand_config(data), [])
        with tempfile.TemporaryDirectory() as td:
            path = os.path.join(td, "custom_brand_config.dart")
            rendered = io_mod.save_brand_config_file(path, data)
            self.assertIn("import 'package:flutter/material.dart';", rendered)
            reparsed = io_mod.parse_brand_config_file(path, "custom_brand")
        self.assertEqual(data, reparsed)

    def test_validation_catches_invalid_fields(self):
        bad = {
            "brandId": "bad",
            "appName": "",
            "securitiesCode": "",
            "securitiesName": "",
            "execName": "bad/name.exe",
            "bundleId": "not_reverse_dns",
            "innoSetupAppId": "bad-guid",
            "imageCompanyLogo": "",
            "imageLoginIllustration": "",
            "primaryColor": "#ZZZZZZ",
            "primaryLightColor": "",
            "primaryDarkColor": "#123",
            "onPrimaryColor": "",
            "onPrimaryLightColor": "",
            "onPrimaryDarkColor": "",
            "useAppUpdate": True,
            "enableAppUpdateInDebug": False,
            "appcastUrl": "ftp://wrong.example/appcast.xml",
            "windowsUpdatePublicKeyAsset": "",
            "defaultServers": [],
        }
        errors = io_mod.validate_brand_config(bad)
        self.assertGreaterEqual(len(errors), 9)

    def test_contrast_on_hex(self):
        self.assertEqual(io_mod.contrast_on_hex("#00529C"), "#FFFFFF")
        self.assertEqual(io_mod.contrast_on_hex("#22D3EE"), "#04232B")


if __name__ == "__main__":
    unittest.main()
