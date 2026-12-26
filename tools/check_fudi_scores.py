"""Check the audible-score requirements and published music, not just titles.

Requires the same local dependencies as build_fudi_orchestra.py.
"""
import hashlib
import json
from itertools import combinations
from pathlib import Path
from tempfile import TemporaryDirectory

from build_fudi_orchestra import ROOT, SCORES, SR, arrange, parse_theme, write_midi, np, sf


def motif(score, theme):
    """Pitch intervals in semitones, with note lengths and rests; key independent."""
    previous = None
    result = []
    for bar in parse_theme(score[theme], score['beats']):
        for degree, duration in bar:
            if degree is None:
                result.append(('rest', duration))
                continue
            octave, index = divmod(degree, 7)
            pitch = score['scale'][index] + octave * 12
            result.append((None if previous is None else pitch - previous, duration))
            previous = pitch
    return result


def check_layers(score, a):
    key = score['id']
    instruments = a['instruments']
    names = {v[0]: name for name, v in instruments.items()}
    assert len(names) == len(instruments) <= 16, key
    if 'percussion' in instruments:
        assert instruments['percussion'][0] == 9, key
    assert min(e[0] for e in a['events'] if e[1]) < .03, key
    assert a['bars'] == (72 if score['boss'] else 64), key
    starts = [s['bar'] for s in a['sections']]
    assert starts == [0, 8, 24, 32, 48, a['bars'] - 8], key
    voices = [set() for _ in range(a['bars'])]
    downbeat = set()
    for beat, _, ch, _, _ in a['notes']:
        voices[int(beat / score['beats'])].add(names[ch])
        if beat == 0:
            downbeat.add(names[ch])
    opener = score['opener']
    if score['boss']:
        assert instruments['percussion'][1] == 0, 'rock drum kit'
        # H03 leads with the electric bass itself.
        rhythm = {'percussion', 'electric_bass', score['rhythm_guitar']}
        assert rhythm | {opener} <= downbeat, (key, downbeat)
        assert all(rhythm <= bar for bar in voices), key
        # The bridge thins for four bars before the orchestral return.
        assert max(map(len, voices[24:28])) < min(map(len, voices[48:64])), key
    else:
        assert voices[:4] == [{opener}] * 4 and len(voices[4]) > 1, key
    layers = [len(set.union(*voices[i:j])) for i, j in zip(starts, starts[1:] + [a['bars']])]
    return dict(bars=a['bars'], downbeat=sorted(downbeat), section_instruments=layers)


def main():
    assets = ROOT / 'card-demo/assets/audio'
    manifest = json.loads((assets / 'manifest.json').read_text(encoding='utf8'))
    registry = json.loads((ROOT / 'assets/registry.json').read_text(encoding='utf8'))
    records = {r['id']: r for r in manifest['assets']}
    backup = ROOT / '.local/fudi-hybrid-v4/previous-score/manifest.json'
    previous = json.loads(backup.read_text(encoding='utf8')) if backup.exists() else None
    assert len(records) == len(manifest['assets']) == 46 and manifest['music_revision'] == 'hybrid-v4'
    bosses = [s for s in SCORES if s['boss']]
    assert {s['id'] for s in bosses} == {f'boss_H{i:02d}' for i in range(1, 9)}
    assert len({s['opener'] for s in SCORES}) == len(SCORES) == 18
    assert {s['id'] for s in SCORES} == {r['id'] for r in records.values() if r['path'].startswith('music/')}
    programs = set()
    rows = []
    for score in SCORES:
        a = arrange(score)
        layers = check_layers(score, a)
        opener = score['opener']
        prog = a['instruments'][opener][1]
        programs.add(prog)
        record = records[score['id']]
        path = assets / record['path']
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        entry = next(r for r in registry['assets'] if r['path'] == 'card-demo/assets/audio/' + record['path'])
        assert digest == record['sha256'] == entry['sha256']
        assert record['revision'] == ('hybrid-v4' if score['boss'] else 'hybrid-v3')
        if previous and not score['boss']:
            assert record in previous['assets'], ('map score changed', score['id'])
        assert record['opener'] == opener and record['solo_opening_bars'] == (0 if score['boss'] else 4)
        assert record['sections'] == a['sections'] and record['bars'] == a['bars']
        assert record['instruments'] == a['counts'] and record['note_count'] == len(a['notes'])
        assert record['loop'] and sf.info(str(path)).subtype == 'VORBIS'
        audio, rate = sf.read(str(path), dtype='float32', always_2d=True)
        assert rate == SR and audio.shape[1] == 2 and np.isfinite(audio).all()
        assert abs(len(audio) - round(a['seconds'] * rate)) <= 1, score['id']
        assert abs(len(audio) / rate - record['seconds']) < .002
        peak = float(np.max(np.abs(audio)))
        rms = float(np.sqrt(np.mean(audio**2)))
        opening_rms = float(np.sqrt(np.mean(audio[:rate*4]**2)))
        seam = float(np.max(np.abs(audio[-1] - audio[0])))
        assert .03 < rms and peak < .95 and opening_rms > .003 and seam < .03, (score['id'], rms, peak, opening_rms, seam)
        cuts = [round(s['seconds'] * rate) for s in a['sections']] + [len(audio)]
        levels = [20 * np.log10(float(np.sqrt(np.mean(audio[i:j]**2)))) for i, j in zip(cuts, cuts[1:])]
        assert len(record['section_rms_db']) == 6 and np.allclose(levels, record['section_rms_db'], atol=.01), score['id']
        midi = ROOT / record['midi']
        with TemporaryDirectory() as folder:
            expected = Path(folder) / midi.name
            write_midi(expected, score, a)
            assert midi.read_bytes() == expected.read_bytes(), midi
        rows.append(dict(id=score['id'], opener=opener, program=prog, instruments=len(a['counts']),
                         solo_opening_bars=record['solo_opening_bars'], section_rms_db=[round(float(x), 2) for x in levels],
                         peak=round(peak,5), rms=round(rms,5), opening_rms=round(opening_rms,5),
                         seam=round(seam,6), **layers))
    assert len(programs) == 18, 'different names must actually use different patches'
    comparisons = []
    for left, right in combinations(bosses, 2):
        lm, rm = motif(left, 'theme_a'), motif(right, 'theme_a')
        assert lm[:12] != rm[:12], 'transposed copies are not independent themes'
        assert [d for _,d in lm[:12]] != [d for _,d in rm[:12]], 'opening rhythm reused'
        maximum = 0
        # Search both A/B themes for shared six-event interval/rhythm phrases.
        for lt in ('theme_a','theme_b'):
            for rt in ('theme_a','theme_b'):
                l, r = motif(left,lt)[1:], motif(right,rt)[1:]
                for i in range(len(l)):
                    for j in range(len(r)):
                        count = 0
                        while i+count<len(l) and j+count<len(r) and l[i+count]==r[j+count]:
                            count += 1
                        maximum = max(maximum,count)
        assert maximum < 6, (left['id'], right['id'], maximum)
        comparisons.append(dict(left=left['id'],right=right['id'],max_shared_interval_rhythm_events=maximum))
    effects = [r for r in manifest['assets'] if not r['path'].startswith('music/')]
    cues = {'evade_counter', 'boss_phase', 'talisman_break', 'mechanism', 'pot_break', 'camp_deal'}
    assert len(effects) == 28 and cues <= {r['id'] for r in effects}
    for record in effects:
        path = assets / record['path']
        entry = next(r for r in registry['assets'] if r['path'] == 'card-demo/assets/audio/' + record['path'])
        assert hashlib.sha256(path.read_bytes()).hexdigest() == record['sha256'] == entry['sha256']
        if record['id'] in cues:
            info = sf.info(str(path))
            assert info.samplerate == 22050 and info.subtype == 'PCM_16' and info.channels == 2
            assert not record['loop'] and 0 < info.duration < 1
        elif previous:
            old = next(r for r in previous['assets'] if r['id'] == record['id'])
            assert old == record, 'environment/SFX metadata or content changed'
    report = dict(revision='hybrid-v4',tracks=rows,boss_comparisons=comparisons,
                  unchanged_effects=22, new_cues=sorted(cues), previous_manifest_checked=previous is not None,
                  limits='Score and signal checks do not replace human listening.')
    evidence = ROOT / '.local/fudi-hybrid-v4/verification.json'
    evidence.parent.mkdir(parents=True,exist_ok=True)
    evidence.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    print(f'PASS: 10 map solos, 8 layered Boss openings, 18 distinct patches, {len(comparisons)} Boss pairs, '
          f'18 decoded OGG/MIDI/hash checks, 22 environment/SFX and 6 action cues. {evidence}')


if __name__ == '__main__':
    main()
