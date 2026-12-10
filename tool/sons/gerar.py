"""Gera os efeitos sonoros do jogo (sintetizados, sem arquivos de terceiros).
Uso: python tool/sons/gerar.py  -> assets/sons/*.wav"""
import math, random, struct, wave, os
R = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'sons')

def salvar(nome, amostras):
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, nome + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, a)) * 26000)) for a in amostras))

def env(i, n, ataque=.01, fim=.6):
    t = i / R; d = n / R
    a = min(1, t / ataque) if ataque else 1
    return a * max(0, 1 - t / d) ** (1 / fim if fim else 1)

def tom(f0, f1, dur, forma='sen', vol=.6):
    n = int(R * dur); fase = 0; out = []
    for i in range(n):
        f = f0 + (f1 - f0) * i / n; fase += 2 * math.pi * f / R
        v = math.sin(fase) if forma == 'sen' else (1 if math.sin(fase) > 0 else -1) * .5 if forma == 'qua' else 2 * (fase / (2 * math.pi) % 1) - 1
        out.append(v * env(i, n) * vol)
    return out

def mix(*partes):
    n = max(len(p) for p in partes); return [sum(p[i] for p in partes if i < len(p)) for i in range(n)]

def depois(seg, s): return [0.0] * int(R * seg) + s

random.seed(3)
# laranja: dois bipes subindo
salvar('laranja', mix(tom(880, 990, .07, 'qua', .35), depois(.06, tom(1320, 1480, .09, 'qua', .3))))
# morte: estalo de ruído + queda
ruido = [random.uniform(-1, 1) * env(i, int(R * .12), .001, .3) * .5 for i in range(int(R * .12))]
salvar('morte', mix(ruido, tom(420, 110, .25, 'saw', .35)))
# água: bloop
salvar('agua', mix(tom(300, 620, .12, 'sen', .6), depois(.05, tom(500, 900, .1, 'sen', .3))))
# vitória: arpejo
notas = [523, 659, 784, 1047]
salvar('vitoria', mix(*[depois(i * .08, tom(f, f, .18, 'qua', .28)) for i, f in enumerate(notas)]))
# toque de botão
salvar('toque', tom(660, 520, .04, 'sen', .4))
# ajuda liberada: brilho
salvar('ajuda', mix(*[depois(i * .06, tom(f, f * 1.01, .14, 'sen', .35)) for i, f in enumerate([784, 988, 1175])]))
print('ok', sorted(os.listdir(OUT)))
