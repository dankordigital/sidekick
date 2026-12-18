#!/usr/bin/env python3
"""Sidekick's translations (assets/l10n/<code>.json; lib/core/i18n.dart).

Run from app/:
  python3 tool/i18n.py                 what each language is missing
  python3 tool/i18n.py --todo pl       the missing texts, numbered "N|English"
  python3 tool/i18n.py --add pl FILE   adds "N|translation" lines for --todo's
                                       numbers (plurals: "N|one: … ‖ other: …")
  python3 tool/i18n.py --prune         drops texts the app no longer uses

A text is its English in tr('…') or, counting, trn(n, 'one', 'other'),
whose key is the 'other' form. Placeholders ({name}) must stay as they are.
"""
import json, os, re, sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L10N = os.path.join(APP, 'assets', 'l10n')
STR = r"'((?:[^'\\]|\\.)*)'"
TR = re.compile(r"\btr\(\s*" + STR)
TRN = re.compile(r"\btrn\(\s*[^,]+,\s*" + STR + r",\s*" + STR)
SLOT = re.compile(r'\{(\w+)\}')
# The forms each language needs for a count (CLDR; lib/core/i18n.dart).
CATS = {
    **dict.fromkeys(['pl', 'ru', 'uk', 'be'], ['one', 'few', 'many']),
    **dict.fromkeys(['cs', 'sk', 'hr', 'sr', 'bs', 'ro', 'lt'], ['one', 'few', 'other']),
    **dict.fromkeys(['ja', 'zh', 'ko', 'vi', 'th', 'id', 'ms', 'lo', 'my', 'km'], ['other']),
    'lv': ['zero', 'one', 'other'], 'sl': ['one', 'two', 'few', 'other'], 'he': ['one', 'two', 'other'],
    'ar': ['zero', 'one', 'two', 'few', 'many', 'other'],
}


def unescape(s):
    return re.sub(r"\\(.)", lambda m: {'n': '\n', 't': '\t'}.get(m[1], m[1]), s)


def keys():
    """Every text in the app, in file order: {english: one-form or None}."""
    out = {}
    for root, _, files in sorted(os.walk(os.path.join(APP, 'lib'))):
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            src = open(os.path.join(root, f), encoding='utf-8').read()
            found = [(m.start(), unescape(m[1]), None) for m in TR.finditer(src)]
            found += [(m.start(), unescape(m[2]), unescape(m[1])) for m in TRN.finditer(src)]
            for _, k, one in sorted(found):
                if one is not None or k not in out:
                    out[k] = one
    return out


def load(lang):
    return json.load(open(os.path.join(L10N, lang + '.json'), encoding='utf-8'))


def save(lang, table):
    with open(os.path.join(L10N, lang + '.json'), 'w', encoding='utf-8') as f:
        json.dump(table, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write('\n')


def langs():
    return sorted(f[:-5] for f in os.listdir(L10N) if f.endswith('.json'))


def todo(lang, all_keys):
    have = load(lang)
    return [(k, one) for k, one in all_keys.items() if k not in have]


def add(lang, path, all_keys):
    missing = todo(lang, all_keys)
    table = load(lang)
    errors = []
    for line in open(path, encoding='utf-8').read().split('\n'):
        m = re.match(r'^(\d+)\|(.*)$', line)
        if not m:
            continue
        en, one = missing[int(m[1]) - 1]
        t = m[2].replace('\\n', '\n')
        want = set(SLOT.findall(en)) | ({'n'} if one is not None else set())
        if one is not None:
            forms = dict(p.partition(': ')[::2] for p in t.split(' ‖ '))
            need = CATS.get(lang.split('_')[0], ['one', 'other'])
            if set(forms) != set(need) or any(not set(SLOT.findall(f)) <= want for f in forms.values()):
                errors.append(f'{m[1]}: forms {sorted(forms)}, needs {need}')
                continue
            forms.setdefault('other', forms[need[-1]])
            table[en] = forms
        elif set(SLOT.findall(t)) != want:
            errors.append(f'{m[1]}: placeholders {sorted(SLOT.findall(t))}, needs {sorted(want)}')
        else:
            table[en] = t
    save(lang, table)
    print('\n'.join(errors) or f'{lang}: {len(table)} texts')


def main(args):
    all_keys = keys()
    if args[:1] == ['--todo']:
        for i, (k, one) in enumerate(todo(args[1], all_keys), 1):
            print(f'{i}|' + k.replace('\n', '\\n') + (f'  [one: {one}]' if one is not None else ''))
    elif args[:1] == ['--add']:
        add(args[1], args[2], all_keys)
    elif args[:1] == ['--prune']:
        for lang in langs():
            table = load(lang)
            save(lang, {k: v for k, v in table.items() if k in all_keys})
    else:
        print(f'{len(all_keys)} texts in the app')
        for lang in langs():
            have = load(lang)
            missing = sum(k not in have for k in all_keys)
            stale = sum(k not in all_keys for k in have)
            print(f'{lang:8} {len(all_keys) - missing:4} translated, {missing} missing, {stale} unused')


main(sys.argv[1:])
