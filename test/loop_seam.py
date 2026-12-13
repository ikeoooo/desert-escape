# R-81b: 曲のループのつなぎ目にクリックノイズがないか（最後と最初のサンプルの差が、ふだんの隣どうしの差と同じくらいか）
import subprocess, sys, array
f = sys.argv[1]
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-f", "f32le", "-"], capture_output=True).stdout
a = array.array("f"); a.frombytes(raw)
diffs = sorted(abs(a[i + 1] - a[i]) for i in range(0, len(a) - 1, 7))
p99 = diffs[int(len(diffs) * 0.99)]
seam = abs(a[0] - a[-1])
ok = seam <= p99
print("RESULT|R-81b|%s|つなぎ目の段差 %.4f（ふだんの 99%% 点 %.4f 以下なら PASS）" % ("PASS" if ok else "FAIL", seam, p99))
