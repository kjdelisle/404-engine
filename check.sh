#!/bin/bash
# Checks whether this machine can run 404 Engine. Changes nothing.
bad=0; ok() { echo "  OK    $*"; }; no() { echo "  STOP  $*"; bad=1; }; hm() { echo "  NOTE  $*"; }
echo "404 Engine: checking this machine"
command -v nvidia-smi > /dev/null || { no "nvidia-smi not found: install NVIDIA driver 580"; exit 1; }
mapfile -t cards < <(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits)
n=0; v=0
for c in "${cards[@]}"; do
  mem=${c##*, }
  [[ $c == *P100* && $mem -gt 15000 ]] && n=$((n+1))
  [[ $c == *V100* && $mem -gt 15000 ]] && v=$((v+1))
done
if [ $n -eq 2 ] && [ ${#cards[@]} -eq 2 ]; then ok "two Tesla P100 16 GB"
elif [ $v -eq 2 ] && [ ${#cards[@]} -eq 2 ]; then ok "two Tesla V100"
elif [ $n -ge 2 ]; then hm "found ${#cards[@]} cards: set CUDA_VISIBLE_DEVICES to the two P100s"
elif [ $v -ge 2 ]; then hm "found ${#cards[@]} cards: set CUDA_VISIBLE_DEVICES to the two V100s"
else no "this needs two Tesla P100 16 GB or two Tesla V100, found: $(printf '%s MiB; ' "${cards[@]}")"
  [[ "${cards[*]}" == *P40* ]] && echo "        Tesla P40: Scream has a build for it: https://github.com/Megla123/Scream-P100"; fi
drv=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -1); [ "${drv%%.*}" -ge 525 ] 2>/dev/null && ok "driver $drv" || no "driver $drv: need NVIDIA driver 525 or newer"
nv=$(command -v nvcc || ls /usr/local/cuda/bin/nvcc 2>/dev/null)
if [ -n "$nv" ]; then v=$("$nv" --version | sed -n 's/.*release \([0-9.]*\).*/\1/p'); [ "${v%%.*}" = 12 ] && ok "CUDA $v" || no "CUDA $v: needs 12.x, 13 can't build for the P100"; else no "nvcc not found: install CUDA 12.9"; fi
ram=$(awk '/MemTotal/{print int($2/1048576)}' /proc/meminfo); [ "$ram" -ge 60 ] && ok "$ram GB of RAM" || no "$ram GB of RAM: needs 64"
for t in gcc cmake git python3 curl; do command -v $t > /dev/null && ok "$t" || no "$t not found"; done
[ $bad = 0 ] && echo "Ready." || { echo "Not ready: fix the lines marked STOP."; exit 1; }
