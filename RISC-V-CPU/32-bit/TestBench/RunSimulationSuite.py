"""
Runs the VHDL testbench suite.

Pairing rule: every design file <name>.vhd in the source folder is tested by
TestBench/<name>_tb.vhd. Files are matched on the file name (case-insensitive),
not on the entity name, so the tb's entity can be called anything.

    python TestBench/RunSimulationSuite.py                     # GHDL, sources in the repo root
    python TestBench/RunSimulationSuite.py --src GUI_BUILD      # sources in another folder
    python TestBench/RunSimulationSuite.py --junit TestBench/build/report.xml --strict

Each source file gets one row in the summary:
    PASS          tb ran and finished without an error/failure assertion
    NO TESTBENCH  no <name>_tb.vhd yet (skipped; counts as a failure with --strict)
    SRC FAIL      the design file itself does not analyze
    ANALYZE FAIL  the testbench does not analyze
    ELAB FAIL     elaboration failed (e.g. tb instantiates an entity that does not exist)
    RUN FAIL      assertion error/failure, nonzero exit, or timeout
    NO SOURCE     a *_tb.vhd with no matching design file (probably a typo in a name)
"""
import argparse
import re
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from collections import namedtuple
from pathlib import Path

testbench_dir = Path(__file__).resolve().parent
repo_root = testbench_dir.parent
utils_dir = testbench_dir / "utils"
build_dir = testbench_dir / "build"
osch_mock_file = utils_dir / "osch_mock.vhd"
print_pkg_file = utils_dir / "print_pkg.vhd"

# Folder with the design .vhd files. Override on the command line with --src.
DEFAULT_SRC_DIR = repo_root

TB_SUFFIX = "_tb"
VHDL_EXTENSIONS = (".vhd", ".vhdl")
ENTITY_PATTERN = re.compile(r"^\s*entity\s+(\w+)\s+is\b", re.IGNORECASE)
GHDL_OPTS = ["--std=08", "--workdir=."]

# Safety net: catch assertion errors even if the simulator exits with 0.
GHDL_ERROR_PATTERN = re.compile(r"\((assertion|report) (error|failure)\)", re.IGNORECASE)
XSIM_ERROR_PATTERN = re.compile(r"^\s*(Error|Failure)\s*:", re.IGNORECASE | re.MULTILINE)

# Characters that are not allowed in XML 1.0 (would break the JUnit report).
XML_INVALID = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f]")

Result = namedtuple("Result", "name status output duration")
SKIP_STATUSES = {"NO TESTBENCH"}


######################################################################################
def _toText(data):
    if data is None:
        return ""
    if isinstance(data, bytes):
        return data.decode(errors="replace")
    return data


def runCmd(cmd, timeout=None):
    try:
        result = subprocess.run(cmd, cwd=build_dir, capture_output=True,
                                text=True, errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        output = _toText(exc.stdout) + _toText(exc.stderr)
        return False, f"{output}\nTIMEOUT: simulation did not finish within {timeout} s"
    return result.returncode == 0, result.stdout + result.stderr


def findTool(name):
    path = shutil.which(name)
    if not path:
        print(f"ERROR: cannot find {name} executable on PATH")
        sys.exit(1)
    return path


######################################################################################
class Ghdl:
    name = "ghdl"
    error_pattern = GHDL_ERROR_PATTERN

    def __init__(self):
        self.exe = findTool("ghdl")

    def analyze(self, file, library="work"):
        return runCmd([self.exe, "-a", *GHDL_OPTS, f"--work={library}", str(file)])

    def elaborate(self, entity):
        return runCmd([self.exe, "-e", *GHDL_OPTS, entity])

    def run(self, entity, timeout):
        # --assert-level=error: an assertion of severity error or failure
        # stops the simulation and gives a nonzero exit code.
        return runCmd([self.exe, "-r", *GHDL_OPTS, entity, "--assert-level=error"],
                      timeout=timeout)


class Vivado:
    name = "vivado"
    error_pattern = XSIM_ERROR_PATTERN

    def __init__(self):
        self.xvhdl = findTool("xvhdl")
        self.xelab = findTool("xelab")
        self.xsim = findTool("xsim")

    def analyze(self, file, library="work"):
        return runCmd([self.xvhdl, "-2008", "-work", library, str(file)])

    def elaborate(self, entity):
        return runCmd([self.xelab, "-L", "machxo2", entity, "-s", f"{entity}_sim"])

    def run(self, entity, timeout):
        return runCmd([self.xsim, f"{entity}_sim", "-R"], timeout=timeout)


######################################################################################
def getEntityName(vhd_file):
    for line in vhd_file.read_text(errors="replace").splitlines():
        match = ENTITY_PATTERN.search(line.split("--", 1)[0])
        if match:
            return match.group(1)
    return None


def listVhdl(folder):
    files = [p for p in folder.iterdir()
             if p.is_file() and p.suffix.lower() in VHDL_EXTENSIONS]
    return sorted(files, key=lambda p: p.name.lower())


def isTestbench(path):
    return path.stem.lower().endswith(TB_SUFFIX)


def pairFiles(src_dir):
    """ match <name>.vhd in src_dir with <name>_tb.vhd in the TestBench folder.
        Returns (sources, pairs, untested sources, orphan testbenches). """
    sources = [p for p in listVhdl(src_dir) if not isTestbench(p)]
    testbenches = {p.stem[:-len(TB_SUFFIX)].lower(): p
                   for p in listVhdl(testbench_dir) if isTestbench(p)}

    pairs, untested = [], []
    for src in sources:
        tb = testbenches.pop(src.stem.lower(), None)
        if tb is None:
            untested.append(src)
        else:
            pairs.append((src, tb))
    orphans = sorted(testbenches.values(), key=lambda p: p.name.lower())
    return sources, pairs, untested, orphans


def checkPaths(src_dir):
    """ stop with a clear mesg if any source folder or file is missing """
    missing = []
    for folder in (src_dir, utils_dir):
        if not folder.is_dir():
            missing.append(f"folder: {folder}")
    for file in (osch_mock_file, print_pkg_file):
        if not file.is_file():
            missing.append(f"file: {file}")

    if missing:
        print("ERROR: missing required paths")
        for item in missing:
            print(f"  {item}")
        sys.exit(1)


def prepareBuildDir():
    # Start from an empty library every run so a deleted or renamed file
    # can never leave a stale unit behind.
    shutil.rmtree(build_dir, ignore_errors=True)
    build_dir.mkdir(parents=True)


######################################################################################
def analyzeUtils(sim):
    for file, library in ((osch_mock_file, "machxo2"), (print_pkg_file, "work")):
        ok, output = sim.analyze(file, library)
        if not ok:
            print(f"ERROR: analyzing {file.name} failed (every testbench needs it)")
            print(output)
            sys.exit(1)


def analyzeSources(sim, sources):
    """ Analyze the design files into work. Files that fail are retried after
        the others, so the compile order does not matter: a file that uses an
        entity or package from another file just succeeds on a later pass.
        Returns {file: error output} for files that never analyzed. """
    pending = list(sources)
    errors = {}
    while pending:
        failed = []
        for file in pending:
            ok, output = sim.analyze(file)
            if ok:
                errors.pop(file, None)
            else:
                errors[file] = output
                failed.append(file)
        if len(failed) == len(pending):     # no progress: the rest are real errors
            break
        pending = failed
    return errors


def runPair(sim, src, tb, src_errors, timeout):
    if src in src_errors:
        return "SRC FAIL", f"{src.name} failed to analyze:\n{src_errors[src]}"

    entity = getEntityName(tb)
    if entity is None:
        return "NO ENTITY", f"no entity declaration found in {tb.name}"

    print(f"--- {src.name} -> {tb.name} (entity {entity})", flush=True)
    ok, output = sim.analyze(tb)
    if not ok:
        return "ANALYZE FAIL", output
    ok, output = sim.elaborate(entity)
    if not ok:
        return "ELAB FAIL", output
    ok, output = sim.run(entity, timeout)
    if not ok or sim.error_pattern.search(output):
        return "RUN FAIL", output
    return "PASS", output


def runSuite(sim, src_dir, timeout):
   # checkPaths(src_dir)
    sources, pairs, untested, orphans = pairFiles(src_dir)
    if not sources and not orphans:
        print(f"ERROR: no .vhd design files found in {src_dir}")
        sys.exit(1)

    print(f"Sources: {src_dir}")
    print(f"Testbenches: {testbench_dir}")
    print(f"{len(pairs)} paired, {len(untested)} without testbench, "
          f"{len(orphans)} testbench(es) without source\n", flush=True)

    prepareBuildDir()
    #analyzeUtils(sim)
    src_errors = analyzeSources(sim, sources)

    results = []
    for src, tb in pairs:
        start = time.monotonic()
        status, output = runPair(sim, src, tb, src_errors, timeout)
        results.append(Result(src.stem, status, output, time.monotonic() - start))
        print(output, flush=True)

    for src in untested:
        if src in src_errors:
            results.append(Result(src.stem, "SRC FAIL",
                                  f"{src.name} failed to analyze:\n{src_errors[src]}", 0.0))
            print(results[-1].output, flush=True)
        else:
            results.append(Result(src.stem, "NO TESTBENCH",
                                  f"expected {testbench_dir.name}/{src.stem}{TB_SUFFIX}.vhd", 0.0))

    for tb in orphans:
        results.append(Result(tb.stem, "NO SOURCE",
                              f"{tb.name} has no matching design file in {src_dir}", 0.0))

    return results


######################################################################################
def isFailure(result, strict):
    if result.status == "PASS":
        return False
    if result.status in SKIP_STATUSES:
        return strict
    return True


def printSummary(results, strict):
    print("=" * 60)
    print("SIMULATION SUMMARY")
    print("=" * 60)
    for r in results:
        print(f"{r.name:<34} {r.status:<14} {r.duration:6.1f} s")
    passed = sum(1 for r in results if r.status == "PASS")
    failed = sum(1 for r in results if isFailure(r, strict))
    skipped = len(results) - passed - failed
    print("-" * 60)
    print(f"{passed} passed, {failed} failed, {skipped} skipped")


def writeJUnit(results, path, suite_name, strict):
    failed = sum(1 for r in results if isFailure(r, strict))
    skipped = sum(1 for r in results if r.status in SKIP_STATUSES and not strict)
    total_time = sum(r.duration for r in results)
    suites = ET.Element("testsuites")
    suite = ET.SubElement(suites, "testsuite", name=suite_name, tests=str(len(results)),
                          failures=str(failed), skipped=str(skipped),
                          time=f"{total_time:.3f}")
    for r in results:
        clean = XML_INVALID.sub("", r.output)
        case = ET.SubElement(suite, "testcase", classname=suite_name, name=r.name,
                             time=f"{r.duration:.3f}")
        if isFailure(r, strict):
            failure = ET.SubElement(case, "failure", message=r.status)
            failure.text = clean
        elif r.status in SKIP_STATUSES:
            ET.SubElement(case, "skipped", message=clean)
        system_out = ET.SubElement(case, "system-out")
        system_out.text = clean
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(suites).write(path, encoding="utf-8", xml_declaration=True)
    print(f"JUnit report written to {path}")


#####################################################################################
if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Run the VHDL testbench suite")
    parser.add_argument("--sim", choices=["ghdl", "vivado", "lattice"], default="vivado",
                        help="simulator to use (default: vivado)")
    parser.add_argument("--src", type=Path, default=DEFAULT_SRC_DIR,
                        help=f"folder with the design .vhd files (default: {DEFAULT_SRC_DIR})")
    parser.add_argument("--junit", type=Path,
                        help="write a JUnit XML report to this path (for GitLab CI)")
    parser.add_argument("--timeout", type=int, default=300,
                        help="max seconds per simulation run (default: 300)")
    parser.add_argument("--strict", action="store_true",
                        help="fail when a design file has no matching *_tb.vhd")
    args = parser.parse_args()

    if args.sim == "ghdl":
        simulator = Ghdl()
    elif args.sim == "vivado":
        simulator = Vivado()
    else:
        print("ERROR: Lattice simulation flow is not implemented yet")
        sys.exit(2)

    results = runSuite(simulator, args.src.resolve(), args.timeout)

    printSummary(results, args.strict)
    if args.junit:
        writeJUnit(results, args.junit.resolve(), f"{args.sim}_simulation", args.strict)

    ran_something = any(r.status == "PASS" or isFailure(r, args.strict) for r in results)
    if not ran_something:
        print("ERROR: no testbench ran")
    all_passed = ran_something and not any(isFailure(r, args.strict) for r in results)
    sys.exit(0 if all_passed else 1)
