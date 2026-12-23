const base = 'http://127.0.0.1:9999';
let mainId, busy = false, running = false;
async function mainWindow() {
  let windows = await chrome.windows.getAll({windowTypes:['normal']});
  let win = windows.find(w=>w.id===mainId) || windows.find(w=>w.focused) || windows[0];
  mainId = win?.id; return win;
}
async function send(path, data) {
  const r = await fetch(base+path,{method:'POST',headers:{'Content-Type':'application/json','X-Vanta-Bridge':chrome.runtime.id},body:JSON.stringify(data),cache:'no-store'});
  if (!r.ok) throw Error(`bridge ${r.status}`); return r.json();
}
async function state() {
  let w=await mainWindow(); if (!w) return [];
  return (await chrome.tabs.query({windowId:w.id})).map(({id,title,url,favIconUrl,active,audible,discarded,index})=>({id,title,url,favIconUrl,active,audible,discarded,index}));
}
async function execute(c) {
  let w=await mainWindow(); if(!w) return;
  let tabs=await state(), active=tabs.find(t=>t.active), selected=tabs.find(t=>t.id===c.id);
  const focus=()=>chrome.windows.update(w.id,{focused:true});
  switch(c.op) {
    case 'activate_tab': if(selected){await chrome.tabs.update(c.id,{active:true}); await focus();} break;
    case 'close_tab': if(selected && tabs.length>1) await chrome.tabs.remove(c.id); else if(selected) await chrome.tabs.update(c.id,{url:'chrome://newtab/'}); break;
    case 'create_tab': await chrome.tabs.create({windowId:w.id,url:c.url||'chrome://newtab/'}); await focus(); break;
    case 'navigate_active': if(active) await chrome.tabs.update(active.id,{url:c.url}); await focus(); break;
    case 'go_back': if(active) await chrome.tabs.goBack(active.id); await focus(); break;
    case 'go_forward': if(active) await chrome.tabs.goForward(active.id); await focus(); break;
    case 'reload': if(active) await chrome.tabs.reload(active.id); await focus(); break;
    case 'focus_or_open_pinned': {
      let t=tabs.find(t=>{try {let u=new URL(t.url);return c.matches.some(([host,p])=>u.hostname===host && u.pathname.startsWith(p));}catch{return false;}});
      if(t) await chrome.tabs.update(t.id,{active:true}); else await chrome.tabs.create({windowId:w.id,url:c.url}); await focus(); break;
    }
  }
}
async function publish(){if(busy)return; busy=true;try{await send('/state',await state());}catch{}finally{busy=false;}}
for(const event of ['onCreated','onUpdated','onRemoved','onActivated','onMoved']) chrome.tabs[event].addListener(publish);
async function loop(){if(running)return;running=true;try{while(true){try{let {commands}=await send('/poll',{});for(let c of commands){try{await execute(c);}catch(e){console.warn(e);}} await publish();}catch{await new Promise(r=>setTimeout(r,1500));}}}finally{running=false;}}
chrome.alarms.create('vanta',{periodInMinutes:0.5});
chrome.alarms.onAlarm.addListener(loop); chrome.runtime.onStartup.addListener(loop); chrome.runtime.onInstalled.addListener(loop); loop();
