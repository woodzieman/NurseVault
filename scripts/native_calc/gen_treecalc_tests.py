#!/usr/bin/env python3
"""Generate TreeCalcTests.swift: one test per leaf path, walking the
branch table exactly as the Swift spec's compute does."""
import html as htmlmod, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
TESTS = os.path.join(ROOT, 'Packages/NurseVaultCore/Tests/NurseVaultCoreTests')
STEMS = ['AnthraxScreening', 'ArterialBloodGas', 'BarrettProgRisk', 'SmallPox']


def parse_branches(src):
    branches = {}
    for m in re.finditer(r'branch\[(\d+)\]\s*=\s*"([^"]*)"', src):
        parts = [htmlmod.unescape(p) for p in m.group(2).split('|')]
        choices = [(parts[i], parts[i + 1]) for i in range(1, len(parts) - 1, 2)]
        branches[int(m.group(1))] = (parts[0], choices)
    return branches


def walk(branches, current, answers):
    question, choices = branches[current]
    if not choices:
        yield answers, question
        return
    for label, target in choices:
        yield from walk(branches, int(target), answers + [(current, label)])


def main():
    methods = []
    for stem in STEMS:
        src = open(os.path.join(DATA, stem + '.htm')).read()
        branches = parse_branches(src)
        paths = list(walk(branches, 1, []))
        name = stem[0].lower() + stem[1:]
        for pi, (answers, endpoint) in enumerate(paths):
            inputs = ', '.join(f'"{bid}": {json.dumps(l, ensure_ascii=False)}'
                               for bid, l in [(f"b{c}", l) for c, l in answers])
            methods.append(
                f'    func test{stem}Path{pi}() {{\n'
                f'        let rows = WatchCalculatorCatalog.{name}.compute([{inputs}])\n'
                f'        XCTAssertEqual(rows?.first?.value, {json.dumps(endpoint, ensure_ascii=False)})\n'
                f'    }}')
    content = ('import XCTest\n@testable import NurseVaultCore\n\n'
               '/// TreeCalc decision tools: one test per leaf path, walked\n'
               '/// from the source branch tables (see handport_treecalc.py).\n'
               'final class TreeCalcTests: XCTestCase {\n\n'
               + '\n\n'.join(methods) + '\n}\n')
    path = os.path.join(TESTS, 'TreeCalcTests.swift')
    open(path, 'w').write(content)
    print(f'wrote {path} ({len(methods)} path tests)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
