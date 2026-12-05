#!/usr/bin/env python3
"""Exercise the release identity check with real signatures, without Apple credentials."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


class SigningRequirementTests(unittest.TestCase):
    def test_rejects_stale_requirement_and_accepts_regenerated_requirement(self):
        with tempfile.TemporaryDirectory(prefix="screenclip-signing-") as directory:
            executable = Path(directory) / "ScreenClip"
            shutil.copy("/usr/bin/true", executable)

            def sign(*arguments):
                subprocess.run(
                    ["codesign", "--force", "--sign", "-", *arguments, str(executable)],
                    check=True, capture_output=True, text=True,
                )

            def verify():
                return subprocess.run(
                    ["bash", str(ROOT / "scripts/verify-signing-requirement.sh"), str(executable)],
                    capture_output=True, text=True,
                )

            # Reproduce the release failure: valid integrity, but a requirement for another signer.
            sign("--requirements", '=designated => identifier "another.signing.identity"')
            subprocess.run(
                ["codesign", "--verify", "--deep", "--strict", str(executable)], check=True
            )
            rejected = verify()
            self.assertNotEqual(rejected.returncode, 0)
            self.assertIn("does not satisfy its own designated signing requirement", rejected.stderr)

            # Keeping requirements reproduces the bug even after re-signing.
            sign("--preserve-metadata=entitlements,requirements,flags")
            self.assertNotEqual(verify().returncode, 0)

            # The release fix retains entitlements/flags but regenerates the identity requirement.
            sign("--preserve-metadata=entitlements,flags")
            accepted = verify()
            self.assertEqual(accepted.returncode, 0, accepted.stderr)

    def test_unsigned_code_is_rejected(self):
        with tempfile.TemporaryDirectory(prefix="screenclip-signing-") as directory:
            executable = Path(directory) / "ScreenClip"
            shutil.copy("/usr/bin/true", executable)
            subprocess.run(["codesign", "--remove-signature", str(executable)], check=True)
            result = subprocess.run(
                ["bash", str(ROOT / "scripts/verify-signing-requirement.sh"), str(executable)],
                capture_output=True, text=True,
            )
            self.assertNotEqual(result.returncode, 0)


if __name__ == "__main__":
    unittest.main()
