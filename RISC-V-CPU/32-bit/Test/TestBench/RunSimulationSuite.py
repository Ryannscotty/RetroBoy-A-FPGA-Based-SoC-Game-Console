"""
Runs the VHDL testbench suite.

Every run:
  1. finds the files that SOURCE_FILES and TESTBENCH_FILES match (glob patterns),
  2. copies them all into TestBench/build, which is emptied at the start of every run,
  3. compiles them there and pairs each design file <name>.vhd with <name>_tb.vhd
     (matched on the file name, case-insensitive, so the tb's entity can be called
     anything),
  4. runs every pair and prints a summary (and a JUnit report with --junit).

What a file is used for depends on its name:
    <name>_tb.vhd           testbench for <name>.vhd
    any other .vhd / .vhdl  design file: compiled, then tested by <name>_tb.vhd
    any other file          data file (hex files ...): only copied, so a testbench
                            can open it by name alone, e.g. "s8_forwarding.txt"
Helper files need no testbench: anything in TestBench/Utils, and files that hold
only packages. They are compiled like the rest and only show up in the summary if
they fail to compile.

Compiler and simulator messages name your original files, not the copies in
build/, so the file to fix is always the one in your source folders.

    python TestBench/RunSimulationSuite.py                     # files from SOURCE_FILES below
    python TestBench/RunSimulationSuite.py --junit TestBench/build/report.xml --strict

Each design file gets one row in the summary:
    PASS          tb ran and finished without an error/failure assertion
    NO TESTBENCH  no <name>_tb.vhd yet (skipped; counts as a failure with --strict)
    SRC FAIL      the design file itself does not analyze
    ANALYZE FAIL  the testbench does not analyze
    ELAB FAIL     elaboration failed (e.g. tb instantiates an entity that does not exist)
    RUN FAIL      assertion error/failure, nonzero exit, or timeout
    NO SOURCE     a *_tb.vhd with no matching design file (probably a typo in a name)
"""
import argparse
import glob
import re
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from collections import namedtuple
from pathlib import Path

######################################################################################
# FILES: edit these lists, like the source list in a Makefile or CMakeLists.txt
#
# Glob patterns, relative to this TestBench folder; absolute paths work too.
#   *    any name, in one folder
#   **   any number of subfolders: "../../DataPath_Unit/**/*.vhd" also takes the
#        files in every subfolder of DataPath_Unit
# A pattern into a folder that does not exist stops the run (usually a typo in the
# path). A pattern that matches no files only gives a warning.
# Running with --src replaces SOURCE_FILES for that one run.
######################################################################################
SOURCE_FILES = [
        "../../*.vhd",
        "../../Control_Unit/*.vhd",
        "../../DataPath_Unit/*.vhd",
        "../../Harzard_Unit/*.vhd",
        "../../MMIO_Unit/**/*.vhd",                 # MMIO controller and its peripheral cores
        "../../Test/*.vhd",
        "../TestBench/Utils/*.vhd",                 # helpers: compiled, no testbench needed
        "../TestBench/Mock_Instructions/*.txt",     # data files the testbenches open
]

TESTBENCH_FILES = [
        "*_tb.vhd",
]

testbench_dir = Path(__file__).resolve().parent
utils_dir = testbench_dir / "Utils"
build_dir = testbench_dir / "sim_test"         # the temporary folder: emptied every run
osch_mock_file = utils_dir / "osch_mock.vhd"
print_pkg_file = utils_dir / "print_pkg.vhd"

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

# copy in build/ -> the original file it came from (filled by copyToBuild)
original_of = {}


######################################################################################
def _toText(data):
    if data is None:
        return ""
    if isinstance(data, bytes):
        return data.decode(errors="replace")
    return data


def showOriginals(text):
    """ messages name the copies in build/: point them at the original files,
        which are the ones to edit. Longest paths first, so a.vhd can't match
        inside a.vhdl. """
    for copy in sorted(original_of, key=lambda p: len(str(p)), reverse=True):
        text = text.replace(str(copy), str(original_of[copy]))
    return text


def runCmd(cmd, timeout=None):
    try:
        result = subprocess.run(cmd, cwd=build_dir, capture_output=True,
                                text=True, errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        output = _toText(exc.stdout) + _toText(exc.stderr)
        return False, showOriginals(
            f"{output}\nTIMEOUT: simulation did not finish within {timeout} s")
    return result.returncode == 0, showOriginals(result.stdout + result.stderr)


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


def isVhdl(path):
    return path.suffix.lower() in VHDL_EXTENSIONS


def isTestbench(path):
    return isVhdl(path) and path.stem.lower().endswith(TB_SUFFIX)


def needsTestbench(path):
    """ design files need a testbench. Helper files don't: anything in Utils,
        and files with only packages in them (no entity). """
    return utils_dir not in path.parents and getEntityName(path) is not None


def byName(paths):
    return sorted(paths, key=lambda p: p.name.lower())


def gatherFiles(patterns, base):
    """ the files the glob patterns match (relative to base), each file once.
        Stops with a clear mesg if a pattern points into a folder that does not
        exist. Files already in build/ are copies from the last run: skipped. """
    files, missing = [], []
    for pattern in patterns:
        full = base / pattern                       # an absolute pattern stays absolute
        matches = [Path(p).resolve() for p in glob.glob(str(full), recursive=True)]
        matches = [p for p in matches if p.is_file() and build_dir not in p.parents]
        if not matches:
            # the part of the pattern before the first wildcard
            fixed = []
            for part in full.parts:
                if any(char in part for char in "*?["):
                    break
                fixed.append(part)
            folder = Path(*fixed)
            if folder.exists():
                print(f"WARNING: {pattern} matches no files")
            else:
                missing.append(f"{pattern}   ({folder.resolve()} does not exist)")
        files.extend(byName(matches))

    if missing:
        print("ERROR: these patterns point to something that does not exist")
        for item in missing:
            print(f"  {item}")
        sys.exit(1)
    return list(dict.fromkeys(files))               # each file once, in order


def checkNames(files):
    """ every file is copied into the one build/ folder, so two files with the same
        name would overwrite each other (and two <name>.vhd would pair with the same
        <name>_tb.vhd): stop with a clear mesg if that happens """
    first_with, clashes = {}, []
    for path in files:
        key = (True, path.stem.lower()) if isVhdl(path) else (False, path.name.lower())
        first = first_with.setdefault(key, path)
        if first != path:
            clashes.append((first, path))

    if clashes:
        print("ERROR: two files with the same name (both would be copied into build/)")
        for first, second in clashes:
            print(f"  {first}")
            print(f"  {second}")
        sys.exit(1)


def checkUtils():
    """ stop with a clear mesg if the files every testbench needs are missing """
    missing = [file for file in (osch_mock_file, print_pkg_file) if not file.is_file()]
    if missing:
        print("ERROR: missing required files")
        for file in missing:
            print(f"  {file}")
        sys.exit(1)


def pairFiles(sources, testbenches):
    """ match <name>.vhd with <name>_tb.vhd.
        Returns (pairs, untested sources, orphan testbenches). """
    tb_for = {tb.stem[:-len(TB_SUFFIX)].lower(): tb for tb in testbenches}
    pairs, untested = [], []
    for src in sources:
        tb = tb_for.pop(src.stem.lower(), None)
        if tb is None:
            untested.append(src)
        else:
            pairs.append((src, tb))
    orphans = byName(tb_for.values())
    return pairs, untested, orphans


def prepareBuildDir():
    # Start from an empty folder every run so a deleted or renamed file
    # can never leave a stale copy or unit behind.
    shutil.rmtree(build_dir, ignore_errors=True)
    build_dir.mkdir(parents=True)


def copyToBuild(files):
    """ copy the files into build/. Returns {original: copy}. """
    copy_of = {}
    for original in files:
        copy = build_dir / original.name
        shutil.copy2(original, copy)
        copy_of[original] = copy
        original_of[copy] = original
    return copy_of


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
    """ src and tb are the copies in build/ """
    if src in src_errors:
        return "SRC FAIL", f"{original_of[src]} failed to analyze:\n{src_errors[src]}"

    entity = getEntityName(tb)
    if entity is None:
        return "NO ENTITY", f"no entity declaration found in {original_of[tb]}"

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


def runSuite(sim, source_patterns, pattern_base, timeout):
    checkUtils()
    files = (gatherFiles(source_patterns, pattern_base)
             + gatherFiles(TESTBENCH_FILES, testbench_dir))
    # osch_mock and print_pkg are compiled by analyzeUtils, into their own libraries
    files = [file for file in dict.fromkeys(files)
             if file not in (osch_mock_file, print_pkg_file)]
    checkNames(files)

    testbenches = byName(file for file in files if isTestbench(file))
    sources = byName(file for file in files if isVhdl(file) and not isTestbench(file))
    data = byName(file for file in files if not isVhdl(file))
    if not sources and not testbenches:
        print("ERROR: no .vhd files found: check SOURCE_FILES and TESTBENCH_FILES")
        sys.exit(1)
    helpers = {src for src in sources if not needsTestbench(src)}
    pairs, untested, orphans = pairFiles(sources, testbenches)
    no_tb = [src for src in untested if src not in helpers]

    print(f"{len(sources) - len(helpers)} design files, {len(helpers)} helper files, "
          f"{len(testbenches)} testbenches, {len(data)} data files")
    print(f"Copied into: {build_dir}")
    print(f"{len(pairs)} paired, {len(no_tb)} without testbench, "
          f"{len(orphans)} testbench(es) without source\n", flush=True)

    prepareBuildDir()
    copy_of = copyToBuild(files)
    analyzeUtils(sim)
    src_errors = analyzeSources(sim, [copy_of[src] for src in sources])

    results = []
    for src, tb in pairs:
        start = time.monotonic()
        status, output = runPair(sim, copy_of[src], copy_of[tb], src_errors, timeout)
        results.append(Result(src.stem, status, output, time.monotonic() - start))
        print(output, flush=True)

    for src in untested:
        if copy_of[src] in src_errors:
            results.append(Result(src.stem, "SRC FAIL",
                                  f"{src} failed to analyze:\n{src_errors[copy_of[src]]}", 0.0))
            print(results[-1].output, flush=True)
        elif src not in helpers:
            results.append(Result(src.stem, "NO TESTBENCH",
                                  f"expected {testbench_dir.name}/{src.stem}{TB_SUFFIX}.vhd", 0.0))

    for tb in orphans:
        results.append(Result(tb.stem, "NO SOURCE",
                              f"{tb} has no matching design file in SOURCE_FILES", 0.0))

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
    parser.add_argument("--src", nargs="+", action="append", metavar="PATTERN",
                        help="use these glob patterns instead of SOURCE_FILES for this run "
                             "(relative to the current folder; --src can be repeated)")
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

    if args.src:
        # "--src a b --src c" arrives as [[a, b], [c]]; relative to the current folder
        source_patterns = [pattern for group in args.src for pattern in group]
        pattern_base = Path.cwd()
    else:
        # SOURCE_FILES patterns are relative to this TestBench folder
        source_patterns = SOURCE_FILES
        pattern_base = testbench_dir
    if not source_patterns:
        print("ERROR: no source files: add some patterns to SOURCE_FILES at the top of this script")
        sys.exit(1)
    results = runSuite(simulator, source_patterns, pattern_base, args.timeout)

    printSummary(results, args.strict)
    if args.junit:
        writeJUnit(results, args.junit.resolve(), f"{args.sim}_simulation", args.strict)

    ran_something = any(r.status == "PASS" or isFailure(r, args.strict) for r in results)
    if not ran_something:
        print("ERROR: no testbench ran")
    all_passed = ran_something and not any(isFailure(r, args.strict) for r in results)
    sys.exit(0 if all_passed else 1)
