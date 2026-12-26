"""Ejecuta GUT completo o agrupa archivos concretos en una sola instancia."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent / "juego"
# GUT solo avisa de lo que no puede cargar y termina con código 0.
SKIPPED = re.compile(rb"Ignoring (?:script|Inner Class) .+|Could not find script: .+|Nothing was run\.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", help="Ejecutable de Godot (en Windows usa la consola)")
    parser.add_argument("archivos", nargs="*", help="Nombres test_*.gd dentro de juego/tests")
    args = parser.parse_args()
    engine = shutil.which(args.godot)
    if not engine:
        parser.error("No se encontró Godot")
    if not (ROOT / ".godot/global_script_class_cache.cfg").is_file():
        parser.error("Importa primero el proyecto con Godot --headless --import")
    scripts = []
    for name in dict.fromkeys(args.archivos):
        if (Path(name).name != name or "," in name or not name.startswith("test_")
                or not name.endswith(".gd") or not (ROOT / "tests" / name).is_file()):
            parser.error(f"Archivo de prueba inválido: {name}")
        scripts.append("res://tests/" + name)
    selection = "-gdir=res://tests"
    if scripts:
        print("Validación parcial. Ejecuta la suite completa antes de integrar.", flush=True)
        selection = "-gtest=" + ",".join(scripts)
    skipped = []
    with subprocess.Popen(
        [Path(engine).resolve(), "--headless", "-s", "addons/gut/gut_cmdln.gd", selection, "-gexit"],
        cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    ) as process:
        for line in process.stdout:
            sys.stdout.buffer.write(line)
            sys.stdout.buffer.flush()
            found = SKIPPED.search(line)
            if found:
                skipped.append(found.group().decode("utf-8", "replace").strip())
        code = process.wait()
    if skipped:
        print("Validación incompleta. GUT omitió pruebas:", *skipped, sep="\n  ", file=sys.stderr)
    return code or int(bool(skipped))


if __name__ == "__main__":
    sys.exit(main())
