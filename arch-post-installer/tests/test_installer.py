import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'scripts'))

import install  # noqa: E402


class TestArchInstaller(unittest.TestCase):
    def test_config_lists_non_empty(self):
        for name in ('pacman.txt', 'shell-pacman.txt', 'aur.txt', 'soltros-aur.txt'):
            items = install.lines(name)
            self.assertTrue(len(items) > 0, f'{name} should not be empty')

    def test_enable_multilib_uncomments(self):
        sample = '[core]\nInclude = /etc/pacman.d/mirrorlist\n\n#[multilib]\n#Include = /etc/pacman.d/mirrorlist\n'
        updated = install.enable_multilib_text(sample)
        self.assertIn('\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n', updated)
        self.assertNotIn('#[multilib]', updated)

    def test_soltros_aur_packages_exist_in_sibling_repo(self):
        aur_dir = ROOT.parent / 'aur_pkgbuilds'
        if not aur_dir.is_dir():
            self.skipTest('Sibling aur_pkgbuilds directory not present')
        for pkg in install.lines('soltros-aur.txt'):
            self.assertTrue((aur_dir / pkg / 'PKGBUILD').is_file(), f'Missing PKGBUILD for {pkg}')

    def test_dry_run(self):
        res = subprocess.run([sys.executable, str(ROOT / 'scripts/install.py'), '--dry-run'], capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertIn('Target: Arch Linux x86_64', res.stdout)
        self.assertIn('Soltros AUR PKGBUILDs', res.stdout)


if __name__ == '__main__':
    unittest.main()
