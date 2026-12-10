import fs from 'node:fs';
import path from 'node:path';
const BASE='https://evoplugin.github.io/';
const escape=value=>String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const formatVersion=value=>String(value).replace(/~beta(\d*)/g,(_,n)=>' Beta'+(n?' '+n:''));
function safeAsset(value){return typeof value==='string'&&/^[A-Za-z0-9][A-Za-z0-9_./-]*\.(png|jpg|jpeg)$/.test(value)&&!value.split('/').includes('..')?value:null;}
function sizeLabel(bytes){return bytes>=1000000?(bytes/1000000).toFixed(1)+' MB':Math.round(bytes/1000)+' KB';}
export function generateDepictions(root,out,available,catalog,options={}){
 const metadata=JSON.parse(fs.readFileSync(path.join(root,'metadata/releases.json'),'utf8'));
 const quarantine=options.quarantine??JSON.parse(fs.readFileSync(path.join(root,'metadata/quarantine.json'),'utf8'));
 const origin=options.origin||BASE;
 const asset=file=>origin+file;
 const directory=path.join(out,'depictions');fs.mkdirSync(directory,{recursive:true});
 const ids=new Set([...available.keys(),...Object.keys(quarantine).filter(id=>quarantine[id].disabled||quarantine[id].versions?.length)]);
 for(const id of ids){
  const known=available.get(id)||new Set(),policy=quarantine[id];if(policy?.hidden)continue;
  const item=metadata[id];if(!item)continue;
  const packages=catalog.filter(p=>p.id===id),current=packages.find(p=>p.architecture==='iphoneos-arm64')||packages[0];
  const withdrawn=policy?.disabled===true||(!current&&!!policy?.versions?.length);
  const versions=item.versions.filter(v=>known.has(v.version)||policy?.versions?.includes(v.version)||item.publishedVersions?.includes(v.version));
  if(!versions.length)throw Error('Missing published history for '+id);
  const version=current?.version||versions[0].version;
  const accent=/^#[a-fA-F0-9]{6}$/.test(item.accent||'')?item.accent:'#86DCA4';
  const banner=safeAsset(item.banner);
  const icon='assets/'+item.icon;
  const screenshots=(item.screenshots||[]).filter(s=>safeAsset(s.file)).map(s=>({url:asset(s.file),accessibilityText:s.caption||item.name}));
  const warning=withdrawn?'Снято с публикации. '+policy.reason:'';
  const note=[item.note,options.notice].filter(Boolean).join('\n\n');
  const compatibility=item.compatibility||'For jailbroken devices. Rootful arm64 and rootless arm64/arm64e packages. The listed iOS range is the project target; complete device and OS coverage has not yet been verified.';
  const facts=[['Version',formatVersion(version)]];
  for(const [arch,title]of[['iphoneos-arm64','Size · rootless'],['iphoneos-arm','Size · rootful']]){const p=packages.find(p=>p.architecture===arch);if(p?.sizeBytes)facts.push([title,sizeLabel(p.sizeBytes)]);}
  facts.push(['iOS Versions',item.iosRange||'12.0 – 18.7.1']);
  if(item.license)facts.push(['License',item.license]);
  const details=[{class:'DepictionMarkdownView',markdown:'**'+item.description+'**'},...(warning?[{class:'DepictionMarkdownView',markdown:'**'+warning+'**'}]:[])];
  if(screenshots.length)details.push({class:'DepictionScreenshotsView',screenshots,itemCornerRadius:14,itemSize:'{194, 346}'});
  if(note)details.push({class:'DepictionMarkdownView',markdown:note});
  details.push({class:'DepictionHeaderView',title:'Compatibility',useBoldText:true},{class:'DepictionMarkdownView',markdown:compatibility},{class:'DepictionHeaderView',title:'Information',useBoldText:true},...facts.map(([title,text])=>({class:'DepictionTableTextView',title,text})),{class:'DepictionHeaderView',title:'Developer',useBoldText:true},{class:'DepictionTableTextView',title:'Name',text:'Неотеч'},{class:'DepictionTableButtonView',title:'Telegram · @NeooTechh',action:'https://t.me/NeooTechh',tintColor:accent},{class:'DepictionHeaderView',title:'Repository',useBoldText:true},{class:'DepictionTableButtonView',title:'Evolution',action:'sileo://source/'+BASE,backupAction:BASE,tintColor:'#86DCA4'});
  const history=versions.map(v=>'## '+formatVersion(v.version)+(v.date?'\n\n'+v.date:'')+'\n\n'+v.changes.map(c=>'- '+c).join('\n')).join('\n\n');
  const depiction={minVersion:'0.4',class:'DepictionTabView',...(banner?{headerImage:asset(banner)}:{}),tintColor:accent,tabs:[{class:'DepictionStackView',tabname:'Details',views:details},{class:'DepictionStackView',tabname:'Changelog',views:[{class:'DepictionMarkdownView',markdown:history}]}]};
  fs.writeFileSync(path.join(directory,id+'.json'),JSON.stringify(depiction,null,2)+'\n');
  const shots=screenshots.length?'<section class="screenshots" aria-label="Screenshots">'+screenshots.map(s=>'<figure><a href="'+escape(s.url)+'" data-screenshot><img src="'+escape(s.url)+'" width="719" height="1280" loading="lazy" alt="'+escape(s.accessibilityText)+'"></a><figcaption>'+escape(s.accessibilityText)+'</figcaption></figure>').join('')+'</section>':'';
  const records=versions.map(v=>'<article class="release"><div class="release-heading"><h2>'+escape(formatVersion(v.version))+'</h2>'+(v.version===version?'<span class="pill">Current</span>':'')+(policy?.versions?.includes(v.version)?'<span class="pill withdrawn">Withdrawn</span>':'')+'</div>'+(v.date?'<time datetime="'+escape(v.date)+'">'+escape(v.date)+'</time>':'')+'<ul>'+v.changes.map(c=>'<li>'+escape(c)+'</li>').join('')+'</ul></article>').join('');
  const sourceButton=withdrawn||!current?'':'<a class="source-button" href="sileo://source/'+BASE+'">Добавить репозиторий</a>';
  const html='<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#122018"><title>'+escape(item.name)+' — Evolution</title><meta name="description" content="'+escape(item.description)+'"><link rel="icon" href="'+escape(asset(icon))+'"><link rel="stylesheet" href="'+origin+'package.css"></head><body class="package-page" style="--accent:'+accent+'"><main class="package-shell"><a class="back-link" href="'+BASE+'">‹ Evolution</a>'+(banner?'<div class="package-banner"><img fetchpriority="high" decoding="async" src="'+escape(asset(banner))+'" alt="'+escape(item.name)+'"></div>':'')+'<header class="package-identity"><img class="package-icon" src="'+escape(asset(icon))+'" width="76" height="76" alt=""><div><h1>'+escape(item.name)+'</h1><p>Неотеч <span>· '+escape(formatVersion(version))+'</span></p></div>'+sourceButton+'</header><nav class="package-tabs" aria-label="Package tabs"><a href="#details" data-tab="details" class="active">Details</a><a href="#changelog" data-tab="changelog">Changelog</a></nav><section id="details" class="tab-panel"><p class="package-description">'+escape(item.description)+'</p>'+(warning?'<p class="notice warning" role="status">'+escape(warning)+'</p>':'')+shots+(note?'<p class="notice">'+escape(note)+'</p>':'')+'<section class="information"><h2>Compatibility</h2><p>'+escape(compatibility)+'</p><h2>Information</h2><dl class="facts">'+facts.map(([key,value])=>'<div><dt>'+escape(key)+'</dt><dd>'+escape(value)+'</dd></div>').join('')+'</dl><h2>Developer</h2><a class="developer-link" href="https://t.me/NeooTechh">Неотеч <span>@NeooTechh ↗</span></a><h2>Repository</h2><a class="repository-link" href="'+BASE+'"><img src="'+BASE+'CydiaIcon.png" width="40" height="40" alt=""><span>Evolution</span><span>›</span></a></section></section><section id="changelog" class="tab-panel"><h2 class="history-title">История версий</h2>'+records+'</section><footer class="package-footer">'+escape(id)+' <span>('+escape(version)+')</span></footer></main><div class="lightbox" hidden role="dialog" aria-modal="true" aria-label="Просмотр скриншота"><button type="button" aria-label="Закрыть">×</button><img alt=""></div><script src="'+origin+'package.js" defer></script></body></html>';
  fs.writeFileSync(path.join(directory,id+'.html'),html);
 }
}

