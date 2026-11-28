#!/usr/bin/env python3
"""İki Convex export ZIP'ini karşılaştırır: tablo bazında satır sayısı + sıralı satır SHA-256, _storage dosya sayısı/boyutu.
Kullanım: compare-exports.py beklenen.zip gerçek.zip  → fark yoksa çıkış 0."""
import hashlib, sys, zipfile

def summary(path):
    z = zipfile.ZipFile(path); tables = {}; files = 0; fsize = 0
    for info in z.infolist():
        n = info.filename
        if n.endswith('/documents.jsonl'):
            lines = sorted(l for l in z.read(n).splitlines() if l.strip())
            tables[n[:-len('/documents.jsonl')]] = (len(lines), hashlib.sha256(b'\n'.join(lines)).hexdigest()[:16])
        elif n.startswith('_storage/') and not n.endswith('documents.jsonl') and not n.endswith('/'):
            files += 1; fsize += info.file_size
    return tables, files, fsize

a, af, asz = summary(sys.argv[1]); b, bf, bsz = summary(sys.argv[2])
diff = [(t, a.get(t), b.get(t)) for t in sorted(set(a) | set(b)) if a.get(t) != b.get(t)]
print(f"tablo={len(a)}/{len(b)} belge={sum(v[0] for v in a.values())}/{sum(v[0] for v in b.values())} storage_dosya={af}/{bf} storage_bayt={asz}/{bsz} fark={len(diff)}")
for t, x, y in diff: print(f"  FARK {t}: {x} -> {y}")
sys.exit(0 if not diff and af == bf and asz == bsz else 1)
