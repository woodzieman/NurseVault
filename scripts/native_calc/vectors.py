#!/usr/bin/env python3
"""Default input vectors for oracle/Swift comparison, built from an IR.

Returns (swift_inputs, oracle_inputs): the same logical case expressed
in each side's input language. Number defaults are typical clinical
values keyed on field id (age 65, weight 70 kg, height 175 cm, ...),
choices pick the second option when present (avoids the all-normal
first option), unit selects keep the source's selected unit.
"""
import re

PEDIATRIC_HINTS = ('pediatric', 'child', 'infant', 'neonatal', 'kids', 'cdc', 'who', 'percentile', 'bloodpressurepercent', 'bodymassindexboys', 'bodymassindexgirls')


def _default_number(field_id, title):
    fid = field_id.lower()
    pediatric = any(h in title.lower() for h in PEDIATRIC_HINTS)
    rules = [
        (('age',), 5 if 'endotracheal' in title.lower() or 'tube' in title.lower() else (3 if 'forheight' in title.lower().replace(' ', '') or 'for height' in title.lower() else (10 if pediatric else 65))),
        (('weight',), 16 if 'forheight' in title.lower().replace(' ', '') or 'for height' in title.lower() else (35 if pediatric else 70)),
        (('height', 'length'), 100 if 'forheight' in title.lower().replace(' ', '') or 'for height' in title.lower() else (140 if pediatric else 175)),
        (('creat',), 1.0), (('sodium',), 140), (('potassium',), 4.0),
        (('chlor',), 100), (('hco3', 'bicarb'), 24), (('glucose',), 100),
        (('hemoglobin', 'hgb'), 14), (('hematocrit', 'hct'), 42),
        (('systolic', 'sbp'), 120), (('diastolic', 'dbp'), 80),
        (('pao2',), 95), (('paco2',), 40), (('temp',), 37),
        (('platelet',), 250), (('wbc',), 8), (('bun', 'urea'), 15),
        (('triglycer',), 150), (('hdl',), 50), (('ldl',), 100),
        (('chol',), 200), (('heart', 'hr'), 72), (('resp',), 16),
        (('map',), 85), (('spo2',), 98), (('bmi',), 27),
        (('alt', 'ast', 'alp'), 30), (('albumin',), 4.2), (('ph',), 7.4),
        (('fio2',), 0.21), (('prevalence', 'sensitivity', 'specificity'), 0.5),
        (('odds',), 0.25), (('fe',), 100), (('tibc',), 300),
        (('retic',), 2), (('fev',), 2.5), (('fvc',), 3.5),
        (('pef',), 400), (('vo2',), 10), (('dlco',), 25),
        (('tp',), 40), (('fp',), 10), (('tn',), 90), (('fn',), 10),
        (('pre',), 80), (('post',), 20), (('score',), 5),
        (('dose', 'mg', 'ml'), 10), (('distance',), 10), (('time',), 5),
    ]
    for keys, value in rules:
        if any(k in fid for k in keys):
            return value
    return 10.0


def _is_unit_select(field):
    units = field.get('unit_options') or []
    factors = {u['value'].split('|')[0] for u in units if u.get('value')}
    return len(units) > 1 and len(factors) > 1


def build_vectors(ir):
    """-> (swift_inputs, oracle_inputs)."""
    swift, oracle = {}, {}
    title = ir.get('title', '')
    seen_checkbox = False
    for f in ir['fields']:
        kind, fid = f['kind'], f['id']
        if kind == 'number':
            value = _default_number(fid, title)
            swift[fid] = str(value)
            oracle[f'{fid}_param'] = value
            if _is_unit_select(f):
                units = f['unit_options']
                idx = next((i for i, u in enumerate(units) if u.get('selected')), 0)
                swift[f'{fid}_unit'] = units[idx]['label']
                oracle[f'{fid}_unit'] = idx
        elif kind == 'radio':
            opts = f.get('options', [])
            if not opts: continue
            idx = 1 if len(opts) > 1 else 0
            swift[fid] = opts[idx]['label']
            oracle[f.get('group', fid)] = idx
        elif kind == 'select':
            scored = [(i, o) for i, o in enumerate(f.get('options', [])) if o.get('value')]
            if not scored: continue
            orig_idx, opt = scored[1] if len(scored) > 1 else scored[0]
            swift[fid] = opt['label']
            oracle[fid] = orig_idx
        elif kind == 'checkbox':
            # Array checkboxes (same id repeated: TJC_box) become a
            # multiChoice count field in Swift and an array in the
            # oracle — select ALL options so both count the full array.
            siblings = [g for g in ir['fields'] if g['kind'] == 'checkbox' and g['id'] == fid]
            if len(siblings) > 1:
                labels = [g.get('label') or fid for g in siblings]
                if len(set(labels)) != len(labels):
                    labels = [f'Joint {i + 1}' for i in range(len(labels))]
                swift[fid] = ','.join(labels)
                oracle[fid] = True
                continue
            # Single checkboxes share one "checklist" field; first only.
            oracle[fid] = True if not seen_checkbox else False
            if not seen_checkbox:
                swift.setdefault('checklist', f.get('label') or fid)
                seen_checkbox = True
    return swift, oracle
