const copyButton=document.getElementById('copy-address');
copyButton.addEventListener('click',async()=>{
 const result=document.getElementById('copy-result');
 try{await navigator.clipboard.writeText(document.getElementById('repo-url').textContent);result.textContent='Скопировано';setTimeout(()=>result.textContent='',2500);}
 catch{result.textContent='Выдели и скопируй адрес выше';}
});
fetch('./catalog.json',{cache:'no-store'}).then(r=>{if(!r.ok)throw Error(r.status);return r.json();}).then(catalog=>{
 const count=catalog.packages.length;
 document.getElementById('package-count').textContent=count?`${count} ${count===1?'пакет':'пакета'}`:'Первая коллекция';
 const app=catalog.packages.find(p=>p.id==='io.evolution.reinstallerpro');
 if(!app)return;
 const action=document.getElementById('app-action');
 if(!/^packages\/[a-zA-Z0-9._+~%-]+\.deb$/.test(app.filename))return;
 action.href='./'+app.filename;action.textContent='Скачать DEB';
 document.getElementById('app-status').textContent=app.version;
 document.getElementById('release-note').textContent='Тестовая сборка. Для переподписания нужен вход в Apple Account внутри приложения. Работа на устройстве ещё проверяется.';
}).catch(()=>{});
