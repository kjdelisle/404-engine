#!/usr/bin/env python3
"""speedtest.py [--port 8080] [--tasks tasks.jsonl] [--n 80]: runs the short Python tasks one after another and prints one line with your speed."""
import argparse, json, os, statistics, subprocess, urllib.request
ap = argparse.ArgumentParser(description=__doc__); ap.add_argument('--port', type=int, default=8080); ap.add_argument('--n', type=int, default=80)
ap.add_argument('--tasks', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tasks.jsonl')); a = ap.parse_args(); base = f'http://127.0.0.1:{a.port}/v1'
model = json.load(urllib.request.urlopen(base + '/models', timeout=10))['data'][0]['id']
ASK = 'Complete the following Python function. Reply with the complete function (including the signature and any imports it needs) in one ```python code block.\n\n```python\n'
def run(prompt):
    b = {'model': model, 'messages': [{'role': 'user', 'content': ASK + prompt + '```'}], 'max_tokens': 8192, 'temperature': 0, 'reasoning_effort': 'off', 'presence_penalty': 0}
    r = urllib.request.Request(base + '/chat/completions', json.dumps(b).encode(), {'Content-Type': 'application/json'})
    return json.load(urllib.request.urlopen(r, timeout=600))['timings']['predicted_per_second']
tasks = [json.loads(l)['prompt'] for l in open(a.tasks)][:a.n]
for _ in range(3): run(tasks[0])   # warm-up, not counted
v = []
for i, t in enumerate(tasks, 1): v.append(run(t)); print(f'\r{i}/{len(tasks)}  {v[-1]:.0f} tok/s   ', end='', flush=True)
try:
    g = [x.split(', ') for x in subprocess.check_output(['nvidia-smi', '--query-gpu=name,power.limit', '--format=csv,noheader'], text=True).strip().split('\n')]; g = [x for x in g if 'P100' in x[0] or 'V100' in x[0]] or g; cards = f'{len(g)}x {g[0][0]} at {g[0][1]}'
except Exception: cards = 'cards unknown'
print(f'\n\n404 Engine | {cards} | {len(v)} Python tasks | middle {statistics.median(v):.0f} tok/s | top {max(v):.0f} | {sum(x >= 404 for x in v)} at 404 or more')
