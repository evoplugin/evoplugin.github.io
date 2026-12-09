import fs from 'node:fs';
import path from 'node:path';
import {execFileSync} from 'node:child_process';
import {gzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import {generateDepictions} from './package-depictions.mjs';
const origin='https://evoplugin.github.io/';
const escape=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export function buildTestingRepository(root,out){
 const quarantine=JSON.parse(fs.readFileSync(path.join(root,'metadata/quarantine.json'),'utf8'));
 const destination=path.join(out,'testing');fs.mkdirSync(destination,{recursive:true});
 const latest=new Map(),available=new Map();const packageRoot=path.join(root,'packages');
 if(fs.existsSync(packageRoot))for(const name of fs.readdirSync(packageRoot).sort()){
  if(!/^[a-zA-Z0-9._+~%-]+\.deb$/.test(name))continue;
  const source=path.join(packageRoot,name);const control=execFileSync('dpkg-deb',['--field',source],{encoding:'utf8'}).trim();
  const fields=Object.fromEntries(control.split(/\r?\n/).filter(l=>/^[\w-]+: /.test(l)).map(l=>{const n=l.indexOf(': ');return[l.slice(0,n),l.slice(n+2)];}));
  if(!quarantine[fields.Package]?.testingVersions?.includes(fields.Version))continue;
  if(!['iphoneos-arm','iphoneos-arm64'].includes(fields.Architecture))throw Error('Invalid testing architecture');
  if(quarantine[fields.Package].versions?.includes(fields.Version))throw Error('Withdrawn version cannot enter testing');
  const key=fields.Package+'|'+fields.Architecture;const prior=latest.get(key);
  if(!available.has(fields.Package))available.set(fields.Package,new Set());available.get(fields.Package).add(fields.Version);
  if(prior){try{execFileSync('dpkg',['--compare-versions',fields.Version,'gt',prior.fields.Version],{stdio:'ignore'});}catch{continue;}}
  latest.set(key,{name,source,control,fields});
 }
 const catalog=[];let index='';
 for(const {name,source,control,fields}of latest.values()){
  const data=fs.readFileSync(source),filename='packages/'+name;
  const hash=algorithm=>createHash(algorithm).update(data).digest('hex');
  index+=control.replace(/^SileoDepiction:.*\n?/gm,'').replace(/^Depiction:.*\n?/gm,'').trim()+`\nDepiction: ${origin}testing/depictions/${fields.Package}.html\nSileoDepiction: ${origin}testing/depictions/${fields.Package}.json\nFilename: ${filename}\nSize: ${data.length}\nMD5sum: ${hash('md5')}\nSHA256: ${hash('sha256')}\n\n`;
  fs.mkdirSync(path.join(destination,'packages'),{recursive:true});fs.copyFileSync(source,path.join(destination,filename));
  catalog.push({id:fields.Package,name:fields.Name,version:fields.Version,architecture:fields.Architecture,filename,description:fields.Description,sizeBytes:data.length,section:fields.Section});
 }
 fs.writeFileSync(path.join(destination,'Packages'),index);fs.writeFileSync(path.join(destination,'Packages.gz'),gzipSync(Buffer.from(index),{level:9}));
 let release='Origin: Evolution Testing\nLabel: Evolution Testing\nSuite: experimental\nVersion: 1.0\nCodename: evolution-testing\nArchitectures: iphoneos-arm64 iphoneos-arm\nComponents: main\nDescription: Evolution opt-in test builds\nDate: '+new Date().toUTCString()+'\n';
 for(const [algorithm,field]of[['md5','MD5Sum'],['sha256','SHA256']]){release+=field+':\n';for(const name of['Packages','Packages.gz']){const data=fs.readFileSync(path.join(destination,name));release+=' '+createHash(algorithm).update(data).digest('hex')+' '+data.length+' '+name+'\n';}}
 fs.writeFileSync(path.join(destination,'Release'),release);fs.writeFileSync(path.join(destination,'catalog.json'),JSON.stringify({name:'Evolution Testing',packages:catalog},null,2)+'\n');
 for(const name of['CydiaIcon.png','style.css'])if(fs.existsSync(path.join(out,name)))fs.copyFileSync(path.join(out,name),path.join(destination,name));
 if(fs.existsSync(path.join(out,'assets')))fs.cpSync(path.join(out,'assets'),path.join(destination,'assets'),{recursive:true});
 const testingPolicy=Object.fromEntries([...available.keys()].map(id=>[id,{...quarantine[id],disabled:false}]));
 const notice=catalog.length?'Тестовый источник для ручной проверки. Enabled выключен по умолчанию. Проверка на физическом устройстве ещё требуется.':'IconCustom и Gestures+ версии 1.1.0 перенесены в основной репозиторий Evolution. Добавь основной источник для обновлений.';
 generateDepictions(root,destination,available,catalog,{quarantine:testingPolicy,notice});
 const unique=[...new Map(catalog.map(p=>[p.id,p])).values()];
 const cards=unique.map(p=>`<article class="app-card"><div><h2>${escape(p.name)}</h2><p>${escape(p.description)}</p><p>${escape(p.version)}</p><a href="./depictions/${encodeURIComponent(p.id)}.html">Описание и история версий</a></div></article>`).join('');
 const html=`<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Evolution Testing</title><link rel="stylesheet" href="./style.css"></head><body><main style="max-width:850px;padding:28px"><h1>Evolution Testing</h1><p>${escape(notice)}</p><p>Gestures+: свайп вверх от центра нижнего края — Домой; потяни вверх и удержи — переключатель. IconCustom: режим редактирования, ручка внизу справа, размеры 1×1, 1×2, 1×4; Customize — оформление всех иконок.</p><div class="actions"><a class="button primary" href="sileo://source/${origin}testing/">Добавить тестовый источник в Sileo</a><a class="button" href="zbra://sources/add/${origin}testing/">Добавить в Zebra</a></div><p><code>${origin}testing/</code></p>${cards||'<p>Сборки готовятся.</p>'}<p>При сбое: Safe Mode → удалить последний включённый твик → Respring. Защита от прерванного старта может автоматически выключить Enabled, но не гарантирует устранения всех сбоев.</p><p><a href="../">Основной репозиторий</a></p></main></body></html>`;
 fs.writeFileSync(path.join(destination,'index.html'),html);
 console.log(`Evolution Testing: ${catalog.length} explicitly allowed package(s).`);
}
