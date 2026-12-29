"""Check the nightly log excerpt without starting a rig or contacting GitHub."""
from pathlib import Path
import re
import subprocess
import unittest


class RigReportingTest(unittest.TestCase):
    def test_failure_excerpt(self):
        script = Path(__file__).with_name("rig_nightly.sh").read_text()
        program = re.search(r"""awk '([^']+)' "\$rlog" """, script)
        self.assertIsNotNone(program)
        log = """script-gate: negative ok: rejected (rc 1, no SCRIPT ERROR, 1 s of 60 s)
display-audit: samples=10 checks=20 failures=0
display-audit: samples=10 checks=20 failures=3
FAIL 10 failures
gmake: *** [mk/m45.mk:71: display-audit] Error 1
SCRIPT ERROR: parse error
make: *** [other] Error 1
"""
        result = subprocess.run(
            ["awk", program.group(1)], input=log, capture_output=True, text=True, check=True,
        )
        self.assertEqual(result.stdout.splitlines(), [
            f"{n}:{line}" for n, line in enumerate(log.splitlines(), 1) if n >= 3
        ])
