"""Render the flight miniatures. Requires numpy, scipy, soundfile and curl.
python3 tools/flight_music.py --fetch   # cache CC0 samples, then render
python3 tools/flight_music.py           # offline from scratch/music

VSCO 2 Community Edition, Versilian Studios. Upright by Simon Dalzell
(Ivy Audio), solo violin from Strings/Solo Violin. Source and CC0 license:
https://github.com/sgossner/VSCO-2-CE/tree/440300901dfe9275fd84e0b7763af1f8443ae62e
"""
import subprocess
import sys
from functools import lru_cache
from pathlib import Path
from urllib.parse import quote

import numpy as np
import soundfile as sf
from scipy import signal

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / 'scratch/music'
OUT = ROOT / 'assets/audio/music'
BASE = 'https://raw.githubusercontent.com/sgossner/VSCO-2-CE/440300901dfe9275fd84e0b7763af1f8443ae62e/'
RATE = 32000
PIANO = {21+2*i: f'p{i:03}' for i in range(12, 31, 2)}
VIOLIN = {69: 'vA4', 72: 'vC5', 76: 'vE5', 81: 'vA5', 84: 'vC6'}


def fetch():
    CACHE.mkdir(parents=True, exist_ok=True)
    paths = {s: f'Keys/Upright Piano/Player_dyn1_rr1_{s[1:]}.wav' for s in PIANO.values()}
    paths.update({s: f'Strings/Solo Violin/Arco Vib/LLVln_ArcoVib_{s[1:]}_p.wav'
                  for s in VIOLIN.values()})
    paths['pluck'] = 'Strings/Solo Violin/Pizz/LLVln_Pizz_E5_p_RR1.wav'
    for name, path in paths.items():
        dest = CACHE / (name+'.wav')
        if not dest.exists():
            subprocess.run(['curl', '-fsSL', '--retry', '2', BASE+quote(path), '-o', dest], check=True)


# Time in seconds, instrument, MIDI pitch, relative gain, sustain, stereo position.
# The opening ninth returns in fragments, sometimes with one note displaced.
PIECES = {
    'paper': [(0.4,'p',50,.62,8,-.24), (1.12,'p',64,.82,7,.1),
              (3.6,'p',69,.5,6,.21), (5.2,'v',76,.27,8,.32), (8.58,'p',66,.41,6,-.1)],
    'drift': [(0,'air',57,.26,13,-.18), (2.2,'p',73,.75,7,.25),
              (3.04,'p',71,.52,6,.2), (7.7,'p',52,.51,7,-.25)],
    'lichen': [(.27,'p',55,.58,8,-.28), (.39,'p',62,.64,8,-.12),
               (2.8,'p',71,.74,7,.3), (6.7,'p',69,.35,6,.19)],
    'veil': [(0,'air',50,.29,14,.15), (2.4,'v',69,.31,9,-.32),
             (6.6,'p',76,.46,6,.25), (7.7,'p',73,.38,6,.12)],
    'rain': [(.3,'p',76,.55,6,.3), (1.16,'p',69,.76,7,.2),
             (1.42,'p',62,.55,7,-.12), (6.22,'p',59,.4,7,-.25)],
    'lift': [(0,'v',81,.27,9,.33), (2.15,'p',57,.58,8,-.24),
             (3.45,'p',64,.67,7,.08), (7.6,'v',78,.19,6,-.18)],
    'halo': [(0,'air',62,.24,13,-.26), (1.4,'v',83,.24,8,.22),
             (5.9,'p',66,.66,7,.08), (6.15,'p',73,.42,6,.21)],
    'shoal': [(0,'air',45,.26,15,-.15), (2.1,'p',64,.69,8,.23),
              (4.4,'p',59,.62,7,.05), (9.7,'p',62,.48,6,-.2)],
    'tide': [(0,'v',72,.27,8,.31), (1.75,'p',55,.58,8,-.2),
             (3.4,'p',69,.66,7,.18), (8.1,'p',67,.42,7,-.07)],
    'hinge': [(.2,'x',76,.52,1.3,-.32), (.93,'x',77,.36,1.3,.34),
              (2.55,'p',59,.58,7,-.12), (3.82,'v',76,.21,5,.24)],
    'hollow': [(.2,'p',49,.48,8,-.22), (1.8,'x',79,.55,1.3,.36),
               (2.15,'x',78,.41,1.3,-.33), (5.2,'p',68,.55,6,.05)],
}


@lru_cache(None)
def sample(name):
    x, rate = sf.read(CACHE / (name+'.wav'), always_2d=True)
    return x.mean(axis=1), rate


def tone(kind, pitch, length):
    bank = {'v': VIOLIN, 'x': {76: 'pluck'}}.get(kind, PIANO)
    root = min(bank, key=lambda p: abs(pitch-p))
    raw, rate = sample(bank[root])
    t = np.arange(round(length*RATE))/RATE
    stretch = 2**((pitch-root)/12)
    if kind == 'air':
        # Overlap grains of the ringing strings, keeping the pitch intact.
        rng = np.random.default_rng(pitch)
        size = RATE*2
        x = np.zeros(len(t)+size)
        window = np.hanning(size)
        for i in range(0, len(t), size//4):
            start = rng.uniform(.75, 3.5)
            grain = np.interp((start+t[:size]*stretch)*rate, np.arange(len(raw)), raw)
            x[i:i+size] += window*grain
        x = x[:len(t)]
    else:
        x = np.interp(t*rate*stretch, np.arange(len(raw)), raw, right=0)
    top = {'p': 2400, 'air': 1350, 'v': 3100, 'x': 3400}[kind]
    x = signal.sosfilt(signal.butter(2, [70, top], fs=RATE, btype='bandpass', output='sos'), x)
    attack, release = {'v': (2.6,3.2), 'air': (4,5), 'p': (.012,2.4), 'x': (.004,.45)}[kind]
    x *= np.sin(np.clip(np.minimum(t/attack, (length-t)/release),0,1)*np.pi/2)**2
    rms = np.sqrt(np.mean(x.reshape(-1, RATE//10)**2, axis=1))
    return x / max(rms)


def render(name, notes):
    n = round((max(at+length for at, _, _, _, length, _ in notes)+6)*RATE)
    mix = np.zeros((n, 2))
    for at, kind, pitch, gain, length, pan in notes:
        x = tone(kind, pitch, length)
        start = round(at*RATE)
        mix[start:start+len(x)] += gain*x[:,None]*np.sqrt([1-pan,1+pan])
    # Diffuse stereo tail with a little pre-delay and a darker late field.
    t = np.arange(6*RATE)/RATE
    rng = np.random.default_rng(19)
    for channel in range(2):
        impulse = rng.normal(size=len(t))*np.exp(-1.17*t)*np.clip((t-.045)*12,0,1)
        impulse = signal.sosfilt(signal.butter(2, 3300, fs=RATE, output='sos'), impulse)
        impulse /= np.linalg.norm(impulse)
        mix[:,channel] += .39*signal.fftconvolve(mix[:,channel], impulse)[:n]
    mix[-RATE:] *= np.linspace(1,0,RATE)[:,None]
    mix *= min(.19, .78/abs(mix).max())
    dest = OUT / (name+'.ogg')
    sf.write(dest, mix, RATE, subtype='VORBIS')
    audio, _ = sf.read(dest)
    print(name, round(n/RATE, 1), 'peak and RMS dB', np.round(20*np.log10(
        [abs(audio).max(), np.sqrt(np.mean(audio**2))]), 1))


if __name__ == '__main__':
    if '--fetch' in sys.argv:
        fetch()
    OUT.mkdir(parents=True, exist_ok=True)
    for title, score in PIECES.items():
        render(title, score)
