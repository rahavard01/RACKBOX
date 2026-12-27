from pathlib import Path
import markdown
output=Path("_site")
output.mkdir(exist_ok=True)
for name in ["index","support","privacy"]:
    source=Path("docs",name+".md").read_text()
    body=markdown.markdown(source.replace(".md)",".html)"),extensions=["tables"])
    title={"index":"RACKBOX","privacy":"RACKBOX Privacy Policy","support":"RACKBOX Support"}[name]
    page="""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>%s</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#10151f;color:#d4dfef;font:16px/1.65 system-ui,sans-serif}header,main,footer{max-width:900px;margin:auto;padding:24px}
header,footer{display:flex;align-items:center;justify-content:space-between;border-bottom:1px solid #304057;flex-wrap:wrap;gap:12px}footer{font-size:14px;border-top:1px solid #304057;border-bottom:0;color:#adbbcb}
b{letter-spacing:2px;color:#eff6ff}a{color:#92d0ff;text-underline-offset:4px}nav{display:flex;gap:20px}nav a{text-decoration:none}a:hover{text-decoration:underline;color:white}
h1,h2,h3{color:#fff;line-height:1.25}h1{font-size:clamp(31px,5vw,46px);margin:26px 0 20px;letter-spacing:-1.2px}h2{margin-top:40px;font-size:23px}
li{padding:5px}li::marker{color:#77c8ff}table{border-collapse:collapse;background:#161f2e;border-radius:14px;overflow:hidden}td,th{padding:14px;text-align:left;vertical-align:top;border-bottom:1px solid #2a394d}th{color:#ace0ff;background:#213044}td:first-child{width:29%%;font-weight:600;color:white}blockquote{background:#282129;margin:24px 0;padding:2px 20px;border-left:4px solid #ff9c80}main{padding-bottom:42px;overflow-wrap:anywhere}@media(max-width:500px){td,th{padding:10px;font-size:14px}header,main,footer{padding:16px}}
</style><header><a href="index.html"><b>RACKBOX</b></a><nav><a href="support.html">Support</a><a href="privacy.html">Privacy</a></nav></header><main>%s</main>
<footer>RACKBOX · Server workspace<a href="mailto:Rahavard01@gmail.com">Rahavard01@gmail.com</a></footer></html>"""%(title,body)
    (output/(name+".html")).write_text(page)
