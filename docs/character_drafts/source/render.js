// node render.js <목록.json> : [{svg, out, w, h, scale}] → 투명 PNG
const {chromium}=require('playwright'); const fs=require('fs');
(async()=>{const L=JSON.parse(fs.readFileSync(process.argv[2]));const b=await chromium.launch();
for(const j of L){const p=await b.newPage({viewport:{width:j.w,height:j.h},deviceScaleFactor:j.scale||1});
await p.setContent(`<style>*{margin:0}svg{display:block}</style>`+j.svg);await p.screenshot({path:j.out,omitBackground:true});await p.close();}
await b.close();})();
