#!/usr/bin/env node
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

function browserPath(){
  if(process.env.CHROME_PATH)return process.env.CHROME_PATH;
  const roots=[process.env.PROGRAMFILES,process.env['PROGRAMFILES(X86)'],process.env.LOCALAPPDATA].filter(Boolean);
  const candidates=[];
  for(const root of roots)candidates.push(
    path.join(root,'Google','Chrome','Application','chrome.exe'),
    path.join(root,'Microsoft','Edge','Application','msedge.exe')
  );
  const found=candidates.find(fs.existsSync);
  if(!found)throw new Error('Chrome or Edge was not found; set CHROME_PATH.');
  return found;
}

async function withBrowser(fn){
  const args=['--hide-scrollbars'];
  if(process.env.PUPPETEER_NO_SANDBOX==='1')args.push('--no-sandbox');
  const browser=await puppeteer.launch({executablePath:browserPath(),headless:'new',args,protocolTimeout:120000});
  try{return await fn(browser)}finally{await browser.close().catch(()=>{})}
}

async function open(browser,url,width,height){
  const page=await browser.newPage();
  await page.setViewport({width:+width,height:+height,deviceScaleFactor:1,isMobile:+width<700,hasTouch:+width<700});
  const errors=[];
  page.on('pageerror',error=>errors.push(error.message));
  await page.goto(url,{waitUntil:'networkidle0',timeout:60000});
  await page.waitForFunction('window.__ready === true',{timeout:60000});
  await new Promise(resolve=>setTimeout(resolve,1200));
  if(errors.length)throw new Error(`Page errors: ${errors.join(' | ')}`);
  return page;
}

async function shot(url,out,width=390,height=844){
  await withBrowser(async browser=>{
    const page=await open(browser,url,width,height);
    await page.screenshot({path:out});
    console.log(`CAPTURE=${out}`);
  });
}

async function jank(url,width=390,height=844){
  await withBrowser(async browser=>{
    const page=await open(browser,url,width,height);
    const stats=await page.evaluate(()=>new Promise(resolve=>{
      const root=document.scrollingElement||document.documentElement;
      const end=Math.max(0,root.scrollHeight-innerHeight),deltas=[],spikes=[];
      let last=performance.now(),y=scrollY;
      const step=Math.max(16,Math.ceil(end/600));
      function tick(){
        const now=performance.now(),delta=now-last;deltas.push(delta);if(delta>40)spikes.push({delta:+delta.toFixed(1),y});last=now;y=Math.min(end,y+step);scrollTo(0,y);
        if(y<end)requestAnimationFrame(tick);else{
          deltas.sort((a,b)=>a-b);const percentile=q=>deltas[Math.min(deltas.length-1,Math.floor(deltas.length*q))];
          resolve({frames:deltas.length,scrolled:end,avg:+(deltas.reduce((a,b)=>a+b,0)/deltas.length).toFixed(1),p95:+percentile(.95).toFixed(1),max:+deltas.at(-1).toFixed(1),over50:deltas.filter(d=>d>50).length,spikes:spikes.slice(0,10)});
        }
      }
      requestAnimationFrame(tick);
    }));
    console.log(JSON.stringify(stats));
    if(stats.max>=50){console.error('JANK=max frame delta exceeded 50ms');process.exitCode=2}else console.log('JANK=PASS');
  });
}

const [mode,url,outOrWidth,widthOrHeight,heightArg]=process.argv.slice(2);
(async()=>{
  if(mode==='shot')await shot(url,outOrWidth,widthOrHeight||390,heightArg||844);
  else if(mode==='jank')await jank(url,outOrWidth||390,widthOrHeight||844);
  else throw new Error('usage: node scripts/verify.js shot <url> <out.png> [width] [height] | jank <url> [width] [height]');
})().catch(error=>{console.error(error.message);process.exit(1)});
