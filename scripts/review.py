import base64,sys,pathlib,time,shutil,os
p=pathlib.Path(sys.argv[1])
for i in range(100):
    if (p/'done').exists():break
    time.sleep(1)
out=pathlib.Path('screens')
out.mkdir(exist_ok=True)
for f in sorted(p.glob('*.png')):
    shutil.copyfile(f,out/f.name)
    data=base64.b64encode(f.read_bytes()).decode()
    for i in range(0,len(data),4096):
        print(f'SHOT:{f.stem}:{data[i:i+4096]}')
assert (p/'done').exists(),list(p.glob('*'))
