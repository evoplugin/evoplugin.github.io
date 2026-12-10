import fs from 'node:fs';
import path from 'node:path';
export function copyWebAssets(root,out){
 const manifest=path.join(root,'assets/optimized/manifest.json');
 if(!fs.existsSync(manifest))return; // Minimal repository-policy fixtures.
 const entries=JSON.parse(fs.readFileSync(manifest,'utf8')).assets;
 for(const entry of entries){
  if(!/^assets\/optimized\/[a-z0-9-]+\.(png|jpg)$/.test(entry.file))throw Error('Unsafe optimized asset');
  const data=fs.readFileSync(path.join(root,entry.file));
  const limit=entry.type==='icon'?65536:entry.type==='banner'?65536:180000;
  if(data.length>limit||data.length!==entry.bytes)throw Error('Web asset budget exceeded: '+entry.file);
  if(entry.type==='icon'&&(data.readUInt32BE(16)>180||data.readUInt32BE(20)>180))throw Error('Oversized icon');
  for(const target of entry.targets){
   if(!/^(CydiaIcon\.png|assets\/[a-z0-9/-]+\.(png|jpg))$/.test(target)||target.includes('..'))throw Error('Unsafe asset target');
   const destination=path.join(out,target);fs.mkdirSync(path.dirname(destination),{recursive:true});fs.writeFileSync(destination,data);
  }
 }
 console.log('Web images: '+entries.length+' assets within enforced size budgets.');
}

