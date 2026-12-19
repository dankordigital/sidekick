#!/usr/bin/env python3
"""The Windows installer's translations (app/windows/installer).

Run from app/ after changing a text in the installer or a table:
  python3 tool/installer_i18n.py          checks the tables, writes Strings.g.cs
  python3 tool/installer_i18n.py --todo   lists texts a language still lacks

Texts are English in the C#, wrapped in L.T("…") (with {0}, {1} for what
changes). The tables are windows/installer/l10n/<code>.json, {English →
translation}; Strings.g.cs is made from them (C# can't be compiled here, so
the generated file is committed and CI builds it). A missing translation
shows English.
"""
import json, os, re, sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = os.path.join(APP, 'windows', 'installer')
L10N = os.path.join(DIR, 'l10n')
CALL = re.compile(r'L\.T\("((?:[^"\\]|\\.)*)"')


def keys():
    out = []
    for f in sorted(os.listdir(DIR)):
        if f.endswith('.cs') and f != 'Strings.g.cs':
            for m in CALL.finditer(open(os.path.join(DIR, f), encoding='utf-8').read()):
                k = m[1].replace('\\"', '"').replace('\\\\', '\\')
                if k not in out:
                    out.append(k)
    return out


def cs(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def main(args):
    all_keys = keys()
    langs = sorted(f[:-5] for f in os.listdir(L10N) if f.endswith('.json'))
    tables = {l: json.load(open(os.path.join(L10N, l + '.json'), encoding='utf-8')) for l in langs}
    problems = []
    for l, t in tables.items():
        for k, v in t.items():
            if set(re.findall(r'\{\d+\}', k)) != set(re.findall(r'\{\d+\}', v)):
                problems.append(f'{l}: placeholders differ in "{v}" for "{k}"')
        missing = [k for k in all_keys if k not in t]
        if args[:1] == ['--todo'] and missing:
            print(f'{l}: ' + ' | '.join(missing))
    if problems:
        sys.exit('\n'.join(problems))
    out = ['// Made by app/tool/installer_i18n.py from l10n/*.json. Don\'t edit by hand.',
           'using System.Collections.Generic;', '', 'namespace SidekickSetup', '{',
           '    static class Strings', '    {',
           '        public static readonly Dictionary<string, Dictionary<string, string>> Tables =',
           '            new Dictionary<string, Dictionary<string, string>>', '            {']
    for l in langs:
        out.append(f'                [{cs(l)}] = new Dictionary<string, string>')
        out.append('                {')
        for k in all_keys:
            if k in tables[l]:
                out.append(f'                    [{cs(k)}] = {cs(tables[l][k])},')
        out.append('                },')
    out += ['            };', '    }', '}', '']
    open(os.path.join(DIR, 'Strings.g.cs'), 'w', encoding='utf-8').write('\n'.join(out))
    print(f'{len(all_keys)} texts, {len(langs)} languages: Strings.g.cs written')


main(sys.argv[1:])
