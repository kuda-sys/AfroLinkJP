from playwright.sync_api import sync_playwright
from pathlib import Path
import base64, json, subprocess
root=Path(__file__).resolve().parents[1]
subprocess.run(['ffmpeg','-y','-f','lavfi','-i','testsrc=size=160x120:rate=24','-f','lavfi','-i','sine=frequency=440:sample_rate=48000','-t','2','-c:v','libvpx','-c:a','libopus','/tmp/afj21_testclip.webm','-loglevel','error'],check=True)
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox','--disable-dev-shm-usage','--autoplay-policy=no-user-gesture-required']);p=b.new_page(viewport={'width':1280,'height':850});p.set_content('<html><body><input type=file id=f><script></script></body></html>');p.add_style_tag(content=(root/'media-studio.css').read_text());p.evaluate((root/'media-studio.js').read_text());p.evaluate("()=>{document.querySelector('#f').onchange=async e=>{try{window.result=await MediaStudio.edit(e.target.files[0])}catch(e){window.editorError=e.message}}}")
 p.locator('#f').set_input_files('/tmp/afj21_testclip.webm');p.wait_for_function("document.querySelector('[data-ms=save]')&&!document.querySelector('[data-ms=save]').disabled");p.locator('[data-ms=ratio]').select_option('1:1');p.locator('[data-filter=Mono]').click();p.locator('[data-ms=start]').fill('0.3');p.locator('[data-ms=end]').fill('1.5');p.locator('[data-ms=save]').click();p.wait_for_function('window.result || window.editorError || document.querySelector(".ms-status")?.textContent.includes("failed")',timeout=20000);print(p.evaluate("({result:window.result?.size,error:window.editorError,status:document.querySelector('.ms-status')?.textContent})"));data=p.evaluate("async()=>Array.from(new Uint8Array(await result.arrayBuffer()))");Path('/tmp/afj21_export.webm').write_bytes(bytes(data));b.close()

subprocess.run(["ffprobe","-v","error","-show_entries","stream=codec_type,width,height,codec_name","-of","json","/tmp/afj21_export.webm"],check=True)
