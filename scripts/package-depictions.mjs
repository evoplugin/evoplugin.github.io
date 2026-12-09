import fs from 'node:fs';
import path from 'node:path';
const base='https://evoplugin.github.io/';
const escape=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export function generateDepictions(root,out,available,catalog){
 const metadata=JSON.parse(fs.readFileSync(path.join(root,'metadata','releases.json'),'utf8'));
 const directory=path.join(out,'depictions');fs.mkdirSync(directory,{recursive:true});
 for(const [id,known]of available){
  const item=metadata[id];if(!item)continue;
  const versions=item.versions.filter(v=>known.has(v.version));
  if(!versions.length)throw Error('Missing published history for '+id);
  const current=catalog.find(p=>p.id===id);
  const history=versions.map(v=>'## '+v.version.replace('~beta',' Beta ')+'\n\n'+v.changes.map(c=>'- '+c).join('\n')).join('\n\n');
  const markdown={class:'DepictionMarkdownView',markdown:history};
  const depiction={minVersion:'0.4',class:'DepictionTabView',headerImage:base+'assets/evolution-banner-v1.png',tabs:[
   {class:'DepictionStackView',tabname:'Описание',views:[{class:'DepictionHeaderView',title:item.name,useBoldText:true},{class:'DepictionMarkdownView',markdown:item.description+(item.note?'\n\n'+item.note:'')},{class:'DepictionTableTextView',title:'Разработчик',text:'Неотеч'},{class:'DepictionTableTextView',title:'Версия',text:current.version},{class:'DepictionTableButtonView',title:'@NeooTechh',action:'https://t.me/NeooTechh'}]},
   {class:'DepictionStackView',tabname:'История версий',views:[markdown]}
  ]};
  fs.writeFileSync(path.join(directory,id+'.json'),JSON.stringify(depiction,null,2)+'\n');
  const records=versions.map(v=>'<article style="margin:24px 0"><h3>'+escape(v.version.replace('~beta',' Beta '))+'</h3><ul>'+v.changes.map(c=>'<li>'+escape(c)+'</li>').join('')+'</ul></article>').join('');
  const html='<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>'+escape(item.name)+' — Evolution</title><link rel="stylesheet" href="../style.css"></head><body><main style="max-width:760px;padding:24px"><article class="app-card"><img class="app-icon" src="../assets/'+escape(item.icon)+'" width="72" height="72" alt=""><div><h1>'+escape(item.name)+'</h1><p>'+escape(item.description)+'</p><p>Неотеч · <a href="https://t.me/NeooTechh">@NeooTechh</a></p></div></article>'+(item.note?'<p>'+escape(item.note)+'</p>':'')+'<h2 style="margin-top:32px">История версий</h2>'+records+'</main></body></html>';
  fs.writeFileSync(path.join(directory,id+'.html'),html);
 }
}
