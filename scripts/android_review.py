from pathlib import Path
import subprocess
out=Path("captures")
out.mkdir(exist_ok=True)
def adb(*args):
    return subprocess.check_output(['adb','exec-out','run-as','com.serverbox.serverbox.test',*args])
for name in adb('find','.','-type','f').decode().splitlines():
    if '/rackreview/' in name and (name.endswith('.png') or name.endswith('/done')):
        (out/Path(name).name).write_bytes(adb('cat',name))
