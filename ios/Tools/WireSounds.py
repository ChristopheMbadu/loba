"""Rebuild the original Word Wires cues with Python 3 and NumPy.
Run from ios/ with: python3 Tools/WireSounds.py Loba/Resources/Sounds
A second output path can be the Android app's src/main/res/raw directory.
"""
import math
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
TAU = 2 * math.pi
PITCHES = (60, 62, 64, 67, 69, 72, 74, 76, 79)
rng = np.random.default_rng(821)


def clock(duration):
    return np.arange(round(duration * RATE)) / RATE


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def add(track, when, samples, gain=1):
    start = round(when * RATE)
    view = track[start:start + len(samples)]
    view += gain * samples[:len(view)]


def pluck(note, length=.54, warmth=1):
    """A thumbed lamella, a short woody fundamental and two coupled upper modes."""
    t = clock(length)
    f = hz(note)
    # Tension relaxes after the attack, then the second tine beats gently against it.
    phase = TAU * f * (t + .00047 * (1 - np.exp(-t/.012)))
    env = (1 - np.exp(-t/.0015))
    pitch = np.sin(phase) + .26 * np.sin(phase * 1.004)
    ring = pitch * np.exp(-t/(.139 * warmth))
    ring += .26 * np.sin(phase * 2.002) * np.exp(-t/.061)
    ring += .15 * np.sin(phase * 3.027) * np.exp(-t/.036)
    ring += .09 * np.sin(phase * 5.18) * np.exp(-t/.017)
    ring += .22 * np.sin(phase * .5) * np.exp(-t/.085)
    return env * ring


def contact():
    """Two close transients for the plug going home, followed by the board resonance."""
    t = clock(.099)
    n = rng.standard_normal(len(t))
    brushed = np.convolve(n, np.hanning(13)/6, mode='same')
    sound = .65 * brushed * np.exp(-t/.0035)
    sound += .59 * np.sin(TAU * (218*t + 2.6*(1-np.exp(-t/.004)))) * np.exp(-t/.016)
    sound += .23 * np.sin(TAU * 1445*t) * np.exp(-t/.0044)
    add(sound, .012, .45 * brushed * np.exp(-t/.003))
    return sound


def motif(events, duration):
    track = np.zeros_like(clock(duration))
    for offset, pitch, gain in events:
        add(track, offset, pluck(pitch, .72, 1.3), gain)
    return track


def release(hi, low, decay):
    t = clock(.38)
    phase = TAU * (low*t + (hi-low)*decay*(1-np.exp(-t/decay)))
    return (np.sin(phase) + .24*np.sin(2.01*phase)) * (1-np.exp(-t/.002)) * np.exp(-t/.057)


def write(dirs, name, signal, level):
    # Short, quiet early reflections. Mono playback works with either phone speaker.
    y = signal.copy()
    for wait, amount in ((.027, .095), (.047, .072), (.074, .041), (.115, .028)):
        add(y, wait, signal, amount)
    y[:24] *= np.linspace(0,1,24)
    y[-1102:] *= np.linspace(1,0,1102)
    y = np.tanh(y*.82)
    y *= (32767 * 10**(level/20)) / np.max(np.abs(y))
    for folder in dirs:
        with wave.open(str(folder / (name+'.wav')), 'wb') as out:
            out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
            out.writeframes(np.rint(y).astype('<i2').tobytes())


def main(dirs):
    for i, note in enumerate(PITCHES):
        cue = np.zeros_like(clock(.51))
        add(cue, 0, contact(), .62)
        add(cue, .008, pluck(note), .84)
        write(dirs, 'wire'+str(i), cue, -11.6 - i*.23)
    undo = release(880, 247, .033)
    add(undo, .06, contact(), .48)
    write(dirs, 'wire_undo', undo, -15)
    miss = np.zeros_like(clock(.46))
    for delay, high, low in [(0,494,392),(.121,392,262)]:
        add(miss, delay, release(high, low, .035))
    write(dirs, 'wire_miss', miss, -13.4)
    write(dirs, 'wire_hint', motif([(0,76,.65),(.093,81,.54)], .55), -15)
    write(dirs, 'wire_win', motif([(0,60,.55),(0,67,.75),(.075,72,.81),(.158,76,.68),
                                    (.238,79,.45),(.238,64,.37)], .86), -9)
    # An answering off-beat figure, then the final open chord.
    write(dirs, 'wire_end', motif([(0,48,.64),(0,64,.64),(.087,67,.60),(.17,72,.56),
                                    (.337,69,.72),(.421,76,.48),(.505,67,.55),
                                    (.67,60,.62),(.67,72,.75),(.71,76,.44),(.76,79,.43)], 1.38), -8.6)


if __name__ == '__main__':
    if len(sys.argv)<2:
        raise SystemExit('Provide one or more existing output directories.')
    main([Path(d) for d in sys.argv[1:]])
