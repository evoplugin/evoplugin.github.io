const copyButton=document.getElementById('copy-address');
const sourceOrigin=/^[a-z0-9-]+\.github\.io$/i.test(location.hostname)?location.origin+'/':'https://evoplugin.github.io/';
document.getElementById('repo-url').textContent=sourceOrigin;
document.querySelectorAll('a[href^="sileo://source/"]').forEach(a=>a.href='sileo://source/'+sourceOrigin);
document.querySelectorAll('a[href^="zbra://sources/add/"]').forEach(a=>a.href='zbra://sources/add/'+sourceOrigin);
copyButton.addEventListener('click',async()=>{
 const result=document.getElementById('copy-result');
 try{await navigator.clipboard.writeText(document.getElementById('repo-url').textContent);result.textContent='Скопировано';setTimeout(()=>result.textContent='',2500);}
 catch{result.textContent='Выдели и скопируй адрес выше';}
});
fetch('./catalog.json',{cache:'no-store'}).then(r=>{if(!r.ok)throw Error(r.status);return r.json();}).then(catalog=>{
 const count=new Set(catalog.packages.map(p=>p.id)).size;
 document.getElementById('package-count').textContent=count?`${count} ${count===1?'пакет':'пакета'}`:'Первая коллекция';
 const newest=id=>catalog.packages.filter(p=>p.id===id).sort((a,b)=>b.version.localeCompare(a.version,undefined,{numeric:true})).find(p=>p.architecture==='iphoneos-arm64');
 const amber=newest('io.evolution.amber');
 if(amber)document.getElementById('amber-status').textContent=amber.version;
 const bootmanager=newest('io.evolution.bootmanager');
 if(bootmanager)document.getElementById('bootmanager-status').textContent=bootmanager.version;
 const app=newest('io.evolution.reinstallerpro');
 if(!app)return;
 const action=document.getElementById('app-action');
 if(!/^packages\/[a-zA-Z0-9._+~%-]+\.deb$/.test(app.filename))return;
 action.href='./'+app.filename;action.textContent='Скачать DEB';
 document.getElementById('app-status').textContent=app.version;
 document.getElementById('release-note').textContent='Тестовая сборка. Для переподписания нужен вход в Apple Account внутри приложения. Работа на устройстве ещё проверяется.';
}).catch(()=>{});
