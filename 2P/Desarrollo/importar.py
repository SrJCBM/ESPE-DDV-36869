"""Importación incremental local para iterar con el editor cerrado (Python 3.10+)."""
import argparse
import hashlib
from pathlib import Path
import os
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent / "juego"
CACHE = ROOT / ".godot"
STAMP = CACHE / "ultima-importacion.sha256"


def inventory(folder):
    with os.scandir(folder) as entries:
        for entry in entries:
            if folder == ROOT and entry.name == ".godot":
                continue
            if entry.is_dir(follow_symlinks=False):
                yield from inventory(Path(entry.path))
            else:
                yield entry.path, entry.stat()


def signature(engine, products=True):
    # Detectar tanto cambios de entrada como la eliminación de recursos importados.
    files = list(inventory(ROOT))
    imported = CACHE / "imported"
    if products and imported.is_dir():
        files.extend(inventory(imported))
    paths = [engine, Path(__file__)]
    if engine.name.endswith("_console.exe"):
        paths.append(engine.with_name(engine.name.replace("_console.exe", ".exe")))
    if products:
        paths.extend([CACHE / "global_script_class_cache.cfg", CACHE / "uid_cache.bin"])
    for path in paths:
        if path.is_file():
            files.append((str(path), path.stat()))
    digest = hashlib.sha256()
    for path, info in sorted(files, key=lambda item: item[0]):
        digest.update(repr((path, info.st_size, info.st_mtime_ns, info.st_ctime_ns)).encode())
    return digest.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", help="Ejecutable de Godot (en Windows usa la consola)")
    parser.add_argument("--forzar", action="store_true")
    args = parser.parse_args()
    engine = shutil.which(args.godot)
    if not engine:
        parser.error("No se encontró Godot")
    engine = Path(engine).resolve()
    if not args.forzar and STAMP.is_file() and STAMP.read_bytes() == signature(engine).encode():
        print("Importación vigente. Se conserva la caché local.")
        return 0
    STAMP.unlink(missing_ok=True)
    before = signature(engine, products=False)
    result = subprocess.run(
        [engine, "--headless", "--path", ROOT, "--import"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    )
    sys.stdout.buffer.write(result.stdout)
    if result.returncode or b"ERROR:" in result.stdout:
        return result.returncode or 1
    if not (CACHE / "global_script_class_cache.cfg").is_file() or not any((CACHE / "imported").glob("*")):
        sys.exit("Godot no generó la caché esperada")
    if before == signature(engine, products=False):
        STAMP.write_bytes(signature(engine).encode())
    else:
        print("Se actualizaron archivos. La siguiente ejecución volverá a validar.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
