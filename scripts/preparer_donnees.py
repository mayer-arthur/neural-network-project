"""Installe les signaux PTB-XL 1.0.3 à 100 Hz et contrôle leurs SHA-256."""
import csv
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import urllib.request
import zipfile

BASE = "https://physionet.org/files/ptb-xl/1.0.3/"
ARCHIVE = ("https://physionet.org/static/published-projects/ptb-xl/"
           "ptb-xl-a-large-publicly-available-electrocardiography-dataset-1.0.3.zip")
cache = Path(os.environ.get("LOCALAPPDATA", Path.home() / ".cache"))
root = Path(os.environ.get("PTBXL_DIR", cache / "neural-network-project" / "ptb-xl-1.0.3"))
root.mkdir(parents=True, exist_ok=True)
zip_path = root / "ptb-xl-1.0.3.zip"
if not zipfile.is_zipfile(zip_path):
    subprocess.run(["curl", "--fail", "--location", "--retry", "3", "--continue-at", "-",
                    "--output", str(zip_path), ARCHIVE], check=True)
with urllib.request.urlopen(BASE + "SHA256SUMS.txt", timeout=60) as response:
    checksum_text = response.read().decode()
hashes = {}
for line in checksum_text.splitlines():
    digest, name = line.split(maxsplit=1)
    hashes[name.strip().lstrip("*").removeprefix("./")] = digest

with zipfile.ZipFile(zip_path) as source:
    meta = next(n for n in source.namelist() if n.endswith("/ptbxl_database.csv"))
    prefix = meta.removesuffix("ptbxl_database.csv")
    with source.open(meta) as stream:
        records = list(csv.DictReader(line.decode("utf-8-sig") for line in stream))
    names = ["ptbxl_database.csv", "scp_statements.csv", "LICENSE.txt"]
    for row in records:
        name = row["filename_lr"]
        if not name.startswith("records100/") or ".." in name.split("/"):
            raise ValueError("Chemin ECG invalide")
        names.extend([name + ".hea", name + ".dat"])
    for name in names:
        dest = root / name
        expected = hashes[name]
        if dest.is_file() and hashlib.sha256(dest.read_bytes()).hexdigest() == expected:
            continue
        blob = source.read(prefix + name)
        if hashlib.sha256(blob).hexdigest() != expected:
            raise ValueError(f"Somme de contrôle incorrecte pour {name}")
        dest.parent.mkdir(exist_ok=True, parents=True)
        with tempfile.NamedTemporaryFile(dir=dest.parent, delete=False) as f:
            f.write(blob)
        Path(f.name).replace(dest)
(root / "SHA256SUMS.txt").write_text(checksum_text, encoding="utf-8")
print(f"{len(records)} ECG, {len(names)} fichiers vérifiés par SHA-256.")
