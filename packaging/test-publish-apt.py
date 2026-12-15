#!/usr/bin/env python3
"""Exercise the approved-release importer with local Debian packages, no network.

Requires the same archive utilities as publish-apt.sh (including apt-utils).
"""

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).with_name("publish-apt.sh").resolve()
VARIANTS = {
    "conky-x11": "x11.generic",
    "conky-x11-nvml": "x11.nvml",
    "conky-wayland": "wayland.generic",
    "conky-wayland-nvml": "wayland.nvml",
    "conky-desktop": "desktop.generic",
    "conky-desktop-nvml": "desktop.nvml",
}

# Stub only the GitHub CLI. Real dpkg-deb and apt-ftparchive handle packages.
GH_STUB = '''#!/usr/bin/env python3
import os
from pathlib import Path
import shutil
import sys
args = sys.argv[1:]
with open(os.environ["GH_CALLS"], "a") as log:
    print(*args, file=log)
assert args[0] == "release", args
if args[1] == "view":
    print(os.environ.get("GH_STABLE", "true"))
elif args[1] == "download":
    assets = Path(os.environ["GH_ASSETS"]) / args[2]
    target = Path(args[args.index("--dir") + 1])
    for i, arg in enumerate(args):
        if arg == "--pattern":
            shutil.copyfile(assets / args[i + 1], target / args[i + 1])
else:
    raise SystemExit("Unexpected gh command")
'''


class ArchiveTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="conky-apt-test-")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.packaging = self.root / "packaging"
        self.packaging.mkdir()
        self.script = self.packaging / SCRIPT.name
        shutil.copy2(SCRIPT, self.script)
        self.assets = self.root / "assets"
        self.calls = self.root / "gh-calls"
        self.site = self.root / "site"
        tools = self.root / "bin"
        tools.mkdir()
        gh = tools / "gh"
        gh.write_text(GH_STUB, encoding="utf-8")
        gh.chmod(0o755)
        self.env = dict(os.environ, PATH=f"{tools}:{os.environ['PATH']}",
                        GH_CALLS=str(self.calls), GH_ASSETS=str(self.assets),
                        GH_STABLE="true")

    def asset(self, tag, package, version, *, legacy=False, control_package=None):
        folder = self.assets / tag
        folder.mkdir(parents=True, exist_ok=True)
        filename = f"{package}_{version}_amd64.deb"
        dest = folder / filename
        with tempfile.TemporaryDirectory(dir=self.root) as tmp:
            control = Path(tmp) / "DEBIAN"
            control.mkdir()
            (control / "control").write_text(
                f"Package: {control_package or package}\nVersion: {version}\n"
                "Architecture: amd64\nMaintainer: Test <test@example.invalid>\n"
                "Description: Local archive test fixture\n", encoding="utf-8")
            subprocess.run(["dpkg-deb", "--build", "--root-owner-group", tmp, str(dest)],
                           check=True, stdout=subprocess.DEVNULL)
        digest = hashlib.sha256(dest.read_bytes()).hexdigest()
        (folder / f"{filename}.sha256").write_text(f"{digest}  {filename}\n", encoding="utf-8")
        fields = [tag, version, digest] if legacy else [tag, package, version, digest]
        return " ".join(fields)

    def legacy(self):
        return self.asset("v1.27.2-wayland-nvml1", "conky-wayland-nvml",
                          "1.27.2-1+wayland.nvml1", legacy=True)

    def variants(self, *, bad_control=False):
        return [self.asset("v1.27.2-variants2", name, f"1.27.2-1+{suffix}2",
                           control_package="wrong-package" if bad_control and name == "conky-x11" else None)
                for name, suffix in VARIANTS.items()]

    def build(self, rows):
        (self.packaging / "apt-releases.txt").write_text("\n".join(rows) + "\n", encoding="utf-8")
        return subprocess.run([str(self.script), "build", str(self.site)], env=self.env,
                              capture_output=True, text=True, timeout=60)

    def assert_rejected(self, rows, message, *, preflight=False):
        result = self.build(rows)
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn(message, result.stderr)
        self.assertFalse((self.site / "apt/dists/testing/Release").exists())
        if preflight:
            self.assertFalse(self.calls.exists(), "invalid manifest accessed GitHub")

    def test_legacy_only(self):
        result = self.build([self.legacy()])
        self.assertEqual(result.returncode, 0, result.stderr)
        badge = json.loads((self.site / "apt/badge.json").read_text())
        self.assertEqual(badge["message"], "1.27.2-1+wayland.nvml1")

    def test_complete_release_and_legacy(self):
        result = self.build([self.legacy(), *self.variants()])
        self.assertEqual(result.returncode, 0, result.stderr)
        apt = self.site / "apt"
        self.assertEqual(len(list((apt / "pool").rglob("*.deb"))), 7)
        packages = (apt / "dists/testing/main/binary-amd64/Packages").read_text()
        for name in VARIANTS:
            self.assertIn(f"Package: {name}\n", packages)
            self.assertIn(f"Filename: pool/main/c/{name}/", packages)
        self.assertEqual(packages.count("Package: conky-wayland-nvml\n"), 2)
        self.assertEqual(json.loads((apt / "badge.json").read_text())["message"],
                         "1.27.2-1+wayland.nvml2")

    def test_partial_release(self):
        self.assert_rejected(self.variants()[:-1], "Incomplete variant release", preflight=True)

    def test_duplicate_release_asset(self):
        rows = self.variants()
        self.assert_rejected([*rows, rows[0]], "Duplicate manifest package", preflight=True)

    def test_wrong_version_profile(self):
        rows = self.variants()
        rows[0] = rows[0].replace("x11.generic2", "wayland.generic2")
        self.assert_rejected(rows, "Version does not match package", preflight=True)

    def test_wrong_release_tag(self):
        rows = self.variants()
        rows[0] = rows[0].replace("variants2", "variants3")
        self.assert_rejected(rows, "Tag does not match package version", preflight=True)

    def test_wrong_package_control(self):
        self.assert_rejected(self.variants(bad_control=True), "Unexpected package name")

    def test_checksum_mismatch(self):
        rows = self.variants()
        rows[0] = rows[0].rsplit(" ", 1)[0] + " " + "0" * 64
        self.assert_rejected(rows, "Release checksum does not match the approved manifest")

    def test_unstable_release(self):
        self.env["GH_STABLE"] = "false"
        self.assert_rejected([self.legacy()], "Release is not published and stable")


if __name__ == "__main__":
    unittest.main()
