#!/usr/bin/env python3
"""Hand-port TreeCalc decision tools into CalculatorSpecs11.swift.

Each `branch[i] = "Question|Label|NextId|..."` entry becomes one
choice field (b<i>); compute walks from branch 1 following the
selected answers until a terminal branch (no choices) and emits its
text as an Interpretation row. Unanswered/mismatched nodes return
nil (the form prompts for the next answer).
"""
import html as htmlmod
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
CORE = os.path.join(ROOT, 'Packages/NurseVaultCore/Sources/NurseVaultCore')

STEMS = ['AnthraxScreening', 'ArterialBloodGas', 'BarrettProgRisk', 'SmallPox']


def parse_branches(src):
    branches = {}
    for m in re.finditer(r'branch\[(\d+)\]\s*=\s*"([^"]*)"', src):
        parts = [htmlmod.unescape(p) for p in m.group(2).split('|')]
        choices = []
        for i in range(1, len(parts) - 1, 2):
            choices.append((parts[i], parts[i + 1]))
        branches[int(m.group(1))] = (parts[0], choices)
    return branches


def build_spec(stem):
    src = open(os.path.join(DATA, stem + '.htm')).read()
    title = htmlmod.unescape(re.search(r'medCalcFontTitleBox">\s*(.*?)\s*</span>', src, re.S).group(1)).strip()
    branches = parse_branches(src)
    fields = []
    node_data = []
    for bid in sorted(branches):
        question, choices = branches[bid]
        if not choices:
            continue
        fields.append(
            'CalcField("b%d", %s, .choice(options: [%s])),'
            % (bid, json.dumps(question, ensure_ascii=False),
               ', '.join(json.dumps(c[0], ensure_ascii=False) for c in choices)))
        node_data.append((bid, choices))
    # Swift-side branch table: id -> [(label, nextId)]
    table = '[' + ', '.join(
        f'{bid}: [{chr(44).join("(" + json.dumps(l, ensure_ascii=False) + ", " + t + ")" for l, t in choices)}]'
        for bid, choices in node_data) + ']'
    name = stem[0].lower() + stem[1:]
    return f'''    public static let {name} = WatchCalculatorSpec(
        id: {json.dumps(stem)},
        title: {json.dumps(title, ensure_ascii=False)},
        category: "Decision Support",
        formulaNote: "Decision tree ported from the Merck dataset TreeCalc — Merck dataset {stem}.htm",
        fields: [
{chr(10).join("            " + f for f in fields)}
        ],
        compute: {{ inputs in
            let choices: [Int: [(String, Int)]] = {table}
            var current = 1
            var visited: Set<Int> = []
            while let options = choices[current] {{
                guard visited.insert(current).inserted else {{ return nil }}
                guard let answer = inputs["b\\(current)"], let next = options.first(where: {{ $0.0 == answer }})?.1 else {{ return nil }}
                current = next
            }}
            let terminals: [String: String] = [
{chr(10).join('                ' + json.dumps(str(k), ensure_ascii=False) + ': ' + json.dumps(v[0], ensure_ascii=False) + ',' for k, v in branches.items() if not v[1])}
            ]
            guard let terminal = terminals["\\(current)"] else {{ return nil }}
            return [WatchCalcRow("Interpretation", terminal)]
        }}
    )'''


def main():
    blocks = [build_spec(s) for s in STEMS]
    content = ('import Foundation\n\n'
               '// MARK: - Native calculators, batch 11 (HAND-PORTED)\n'
               '//\n'
               '// TreeCalc decision tools — see\n'
               '// scripts/native_calc/handport_treecalc.py.\n\n'
               'extension WatchCalculatorCatalog {\n\n'
               + '\n\n'.join(blocks) + '\n}\n')
    path = os.path.join(CORE, 'CalculatorSpecs11.swift')
    open(path, 'w').write(content)
    cat_path = os.path.join(CORE, 'WatchCalculators.swift')
    cat = open(cat_path).read()
    for name in ('anthraxScreening', 'arterialBloodGas', 'barrettProgRisk', 'smallPox'):
        cat = re.sub(rf'(?m)^\s+{name},$', '', cat)
    anchor = '        volumeConversion,'
    insert_at = cat.index(anchor) + len(anchor)
    cat = cat[:insert_at] + '\n        anthraxScreening,\n        arterialBloodGas,\n        barrettProgRisk,\n        smallPox,' + cat[insert_at:]
    open(cat_path, 'w').write(cat)
    print(f'wrote {path} ({len(STEMS)} TreeCalc specs)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
