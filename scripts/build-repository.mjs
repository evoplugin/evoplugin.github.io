import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';
import {gzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import {generateDepictions} from './package-depictions.mjs';
import {buildTestingRepository} from './build-testing-repository.mjs';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const out=path.join(root,'public');
// Rebuild this fixed generated directory so removed packages cannot survive
// a second build as directly downloadable stale files.
if(path.relative(root,out)!=='public')throw Error('Invalid repository output path');
fs.rmSync(out,{recursive:true,force:true});
fs.mkdirSync(out,{recursive:true});
fs.cpSync(path.join(root,'web'),out,{recursive:true});
fs.mkdirSync(path.join(out,'assets'),{recursive:true});
fs.copyFileSync(path.join(root,'assets','evolution.png'),path.join(out,'CydiaIcon.png'));
fs.copyFileSync(path.join(root,'assets','evolution-banner-v1.png'),path.join(out,'assets','evolution-banner-v1.png'));
for(const name of ['banners','screenshots'])if(fs.existsSync(path.join(root,'assets',name)))fs.cpSync(path.join(root,'assets',name),path.join(out,'assets',name),{recursive:true});
if(fs.existsSync(path.join(root,'assets','evolution-banner-v2.png')))fs.copyFileSync(path.join(root,'assets','evolution-banner-v2.png'),path.join(out,'assets','evolution-banner-v2.png'));
if(fs.existsSync(path.join(root,'assets','evolution-banner-v3.png')))fs.copyFileSync(path.join(root,'assets','evolution-banner-v3.png'),path.join(out,'assets','evolution-banner-v3.png'));
for(const name of ['iconcustom','gestures','tgupdatebypass','newos','parallelanimations'])if(fs.existsSync(path.join(root,name,'icon.png')))fs.copyFileSync(path.join(root,name,'icon.png'),path.join(out,'assets',name+'.png'));
fs.copyFileSync(path.join(root,'native','icon.png'),path.join(out,'assets','ioshelper.png'));
if(fs.existsSync(path.join(root,'assets','amber.png')))fs.copyFileSync(path.join(root,'assets','amber.png'),path.join(out,'assets','amber.png'));
for(const name of ['ioshelper','amber','iconcustom','gestures'])if(fs.existsSync(path.join(out,'assets',name+'.png')))fs.copyFileSync(path.join(out,'assets',name+'.png'),path.join(out,'assets',name+'-v4.png'));
fs.writeFileSync(path.join(out,'.nojekyll'),'');
const packageRoot=path.join(root,'packages');
const quarantine=JSON.parse(fs.readFileSync(path.join(root,'metadata','quarantine.json'),'utf8'));
const metadata=JSON.parse(fs.readFileSync(path.join(root,'metadata','releases.json'),'utf8'));
let index='';const catalog=[],depictionCatalog=[];const available=new Map();
const latest=new Map();
if(fs.existsSync(packageRoot))for(const name of fs.readdirSync(packageRoot).sort()){
 if(!/^[a-zA-Z0-9._+~%-]+\.deb$/.test(name))continue;
 const source=path.join(packageRoot,name);const data=fs.readFileSync(source);
 const control=execFileSync('dpkg-deb',['--field',source],{encoding:'utf8'}).trim();
 const fields=Object.fromEntries(control.split(/\r?\n/).filter(l=>/^[\w-]+: /.test(l)).map(l=>{const n=l.indexOf(': ');return[l.slice(0,n),l.slice(n+2)];}));
 if(!fields.Package||!fields.Version||!['iphoneos-arm64','iphoneos-arm','all'].includes(fields.Architecture))throw Error('Invalid package: '+name);
 if(quarantine[fields.Package]?.disabled || quarantine[fields.Package]?.versions?.includes(fields.Version))continue;
 if(quarantine[fields.Package]?.releaseVersions&&!quarantine[fields.Package].releaseVersions.includes(fields.Version))continue;
 if(!available.has(fields.Package))available.set(fields.Package,new Set());
 available.get(fields.Package).add(fields.Version);
 // Hidden releases remain reachable through existing direct links after
 // newer hidden builds are added; quarantine checks above still apply.
 if(metadata[fields.Package]?.hidden){
  fs.mkdirSync(path.join(out,'packages'),{recursive:true});
  fs.copyFileSync(source,path.join(out,'packages',name));
 }
 const key=fields.Package+'|'+fields.Architecture;
 const previous=latest.get(key);
 if(previous){try{execFileSync('dpkg',['--compare-versions',fields.Version,'gt',previous.fields.Version],{stdio:'ignore'});}catch{continue;}}
 latest.set(key,{name,source,data,control,fields});
}
for(const {name,source,data,control,fields} of latest.values()){
 const filename='packages/'+name;
 const hash=algorithm=>createHash(algorithm).update(data).digest('hex');
 const entry={id:fields.Package,name:fields.Name,version:fields.Version,architecture:fields.Architecture,filename,description:fields.Description,sizeBytes:data.length,section:fields.Section};
 fs.mkdirSync(path.join(out,'packages'),{recursive:true});fs.copyFileSync(source,path.join(out,filename));
 depictionCatalog.push(entry);
 // Hidden packages keep their existing direct downloads and depictions.
 // Only discovery through APT indexes and the website catalog is suppressed.
 if(metadata[fields.Package]?.hidden)continue;
 const details=control.replace(/^SileoDepiction:.*\n?/gm,'').replace(/^Depiction:.*\n?/gm,'').trim();
 index+=details+'\nDepiction: https://evoplugin.github.io/depictions/'+fields.Package+'.html\nSileoDepiction: https://evoplugin.github.io/depictions/'+fields.Package+'.json\nFilename: '+filename+'\nSize: '+data.length+'\nMD5sum: '+hash('md5')+'\nSHA256: '+hash('sha256')+'\n\n';
 catalog.push(entry);
}
fs.writeFileSync(path.join(out,'Packages'),index);
generateDepictions(root,out,available,depictionCatalog);
fs.writeFileSync(path.join(out,'Packages.gz'),gzipSync(Buffer.from(index),{level:9}));
let release='Origin: Evolution\nLabel: Evolution\nSuite: stable\nVersion: 1.0\nCodename: evolution\nArchitectures: iphoneos-arm64 iphoneos-arm\nComponents: main\nDescription: Evolution - independent iOS tweaks\nDate: '+new Date().toUTCString()+'\n';
for(const [algorithm,field]of[['md5','MD5Sum'],['sha256','SHA256']]){
 release+=field+':\n';
 for(const name of ['Packages','Packages.gz']){const data=fs.readFileSync(path.join(out,name));release+=' '+createHash(algorithm).update(data).digest('hex')+' '+data.length+' '+name+'\n';}
}
fs.writeFileSync(path.join(out,'Release'),release);
fs.writeFileSync(path.join(out,'catalog.json'),JSON.stringify({name:'Evolution',packages:catalog},null,2)+'\n');
// Keep the previously used flat source URL working with the new catalog.
const alias=path.join(out,'theipos');fs.mkdirSync(alias,{recursive:true});
for(const name of ['Release','Packages','Packages.gz','CydiaIcon.png','sileo-featured.json'])fs.copyFileSync(path.join(out,name),path.join(alias,name));
if(fs.existsSync(path.join(out,'packages')))fs.cpSync(path.join(out,'packages'),path.join(alias,'packages'),{recursive:true});
console.log(`Evolution repository: ${catalog.length} verified package(s).`);
buildTestingRepository(root,out);

