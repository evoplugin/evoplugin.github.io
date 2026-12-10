import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import assert from 'node:assert/strict';
import {fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';
import {generateDepictions} from '../package-depictions.mjs';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'../..');
const temporary=fs.mkdtempSync(path.join(os.tmpdir(),'evolution-policy-'));
const metadata={
 'io.test.good':{name:'Good',icon:'good.png',description:'iOS 12.0-18.7.1 - Good app.',versions:[
  {version:'2.0.0',changes:['Not published']},
  {version:'1.1.0',changes:['Current release']},
  {version:'1.0.0',changes:['First release']}]},
 'io.test.withdrawn':{name:'Withdrawn',icon:'withdrawn.png',description:'iOS 12.0-18.7.1 - Withdrawn app.',versions:[
  {version:'1.0.0~dev2',changes:['Not a release']},
  {version:'1.0.0~beta1',changes:['Withdrawn beta']}]}
};
const quarantine={'io.test.withdrawn':{disabled:true,versions:['1.0.0~beta1'],testingVersions:['1.0.0~dev2'],reason:'Do not install <unsafe>.'}};
try {
 fs.mkdirSync(path.join(temporary,'metadata'));
 const saveMetadata=()=>fs.writeFileSync(path.join(temporary,'metadata/releases.json'),JSON.stringify(metadata));
 saveMetadata();
 fs.writeFileSync(path.join(temporary,'metadata/quarantine.json'),JSON.stringify(quarantine));
 const available=new Map([['io.test.good',new Set(['1.0.0','1.1.0'])]]);
 generateDepictions(temporary,temporary,available,[{id:'io.test.good',version:'1.1.0'}]);
 const good=JSON.parse(fs.readFileSync(path.join(temporary,'depictions/io.test.good.json')));
 assert.equal(good.tabs.length,2);
 assert.equal(good.tabs[1].tabname,'Changelog');
 const history=good.tabs[1].views[0].markdown;
 assert(history.includes('1.0.0')&&history.includes('1.1.0'));
 assert(!history.includes('2.0.0'));
 const withdrawn=JSON.parse(fs.readFileSync(path.join(temporary,'depictions/io.test.withdrawn.json')));
 assert(JSON.stringify(withdrawn.tabs[0]).includes('Снято с публикации'));
 assert(withdrawn.tabs[1].views[0].markdown.includes('Beta 1'));
 assert(!JSON.stringify(withdrawn).includes('dev2'));
 const html=fs.readFileSync(path.join(temporary,'depictions/io.test.withdrawn.html'),'utf8');
 assert(html.includes('&lt;unsafe&gt;'));
 assert(!html.includes('<unsafe>'));
 assert(!html.includes('sileo://')&&!html.includes('.deb'));
 console.log('Depictions: published history, withdrawal notice and HTML escaping passed.');

 if(process.platform==='linux') {
  for(const name of ['scripts','web','assets','native','packages'])fs.mkdirSync(path.join(temporary,name),{recursive:true});
  for(const name of ['build-repository.mjs','package-depictions.mjs','render-package-page.mjs','build-testing-repository.mjs','web-assets.mjs'])fs.copyFileSync(path.join(root,'scripts',name),path.join(temporary,'scripts',name));
  fs.writeFileSync(path.join(temporary,'web/sileo-featured.json'),'{}');
  for(const name of ['assets/evolution.png','assets/evolution-banner-v1.png','native/icon.png'])fs.writeFileSync(path.join(temporary,name),'fixture');
  function deb(id,version,arch) {
   const stage=path.join(temporary,'stage');fs.mkdirSync(path.join(stage,'DEBIAN'),{recursive:true});
   fs.writeFileSync(path.join(stage,'DEBIAN/control'),`Package: ${id}\nVersion: ${version}\nArchitecture: ${arch}\nMaintainer: Test\nDescription: iOS 12.0-18.7.1 - Fixture\n`);
   const destination=path.join(temporary,'packages',`${id}_${version}_${arch}.deb`);
   execFileSync('dpkg-deb',['--build','--root-owner-group',stage,destination],{stdio:'ignore'});
  }
  deb('io.test.good','1.0.0','iphoneos-arm');
  deb('io.test.good','1.1.0','iphoneos-arm');
  deb('io.test.good','1.1.0','iphoneos-arm64');
  deb('io.test.withdrawn','1.0.0~beta1','iphoneos-arm');
  deb('io.test.withdrawn','1.0.0~dev2','iphoneos-arm64');
  metadata['io.test.hidden']={...metadata['io.test.good'],name:'Hidden',hidden:true};saveMetadata();
  deb('io.test.hidden','1.1.0','iphoneos-arm');
  deb('io.test.hidden','1.0.0','iphoneos-arm');
  fs.mkdirSync(path.join(temporary,'public/packages'),{recursive:true});
  fs.writeFileSync(path.join(temporary,'public/packages/withdrawn-stale.deb'),'stale');
  execFileSync(process.execPath,[path.join(temporary,'scripts/build-repository.mjs')],{stdio:'pipe'});
  const catalog=JSON.parse(fs.readFileSync(path.join(temporary,'public/catalog.json')));
  assert.equal(catalog.packages.length,2);
  assert(catalog.packages.every(p=>p.id==='io.test.good'&&p.version==='1.1.0'));
  const index=fs.readFileSync(path.join(temporary,'public/Packages'),'utf8');
  assert(!index.includes('io.test.withdrawn'));
  assert(index.includes('SileoDepiction: https://evoplugin.github.io/depictions/io.test.good.json'));
  assert(!index.includes('io.test.hidden'));
  assert.equal(fs.readdirSync(path.join(temporary,'public/packages')).length,4);
  assert.equal(fs.readdirSync(path.join(temporary,'public/theipos/packages')).length,4);
  assert(fs.existsSync(path.join(temporary,'public/packages/io.test.hidden_1.1.0_iphoneos-arm.deb')));
  assert(fs.existsSync(path.join(temporary,'public/packages/io.test.hidden_1.0.0_iphoneos-arm.deb')));
  assert(!fs.readFileSync(path.join(temporary,'public/depictions/io.test.hidden.html'),'utf8').includes('Снято с публикации'));
  assert(fs.existsSync(path.join(temporary,'public/depictions/io.test.withdrawn.html')));
  const testing=JSON.parse(fs.readFileSync(path.join(temporary,'public/testing/catalog.json')));
  assert.equal(testing.packages.length,1);
  assert.equal(testing.packages[0].version,'1.0.0~dev2');
  const testingIndex=fs.readFileSync(path.join(temporary,'public/testing/Packages'),'utf8');
  assert(testingIndex.includes('/testing/depictions/io.test.withdrawn.json'));
  assert(!testingIndex.includes('1.0.0~beta1'));
  assert(!testingIndex.includes('io.test.good'));
  quarantine['io.test.withdrawn'].testingVersions=['1.0.0~beta1'];
  fs.writeFileSync(path.join(temporary,'metadata/quarantine.json'),JSON.stringify(quarantine));
  assert.throws(()=>execFileSync(process.execPath,[path.join(temporary,'scripts/build-repository.mjs')],{stdio:'pipe'}),error=>error.stderr.toString().includes('Withdrawn version cannot enter testing'));
  quarantine['io.test.withdrawn'].testingVersions=['1.0.0~dev2'];
  fs.writeFileSync(path.join(temporary,'metadata/quarantine.json'),JSON.stringify(quarantine));
  console.log('APT: latest versions, all-version quarantine and removal of stale DEBs passed.');
  console.log('Visibility: hidden package omitted from discovery; direct download and depiction preserved.');
  console.log('Testing source: explicit versions only; withdrawn versions rejected even when incorrectly allowlisted.');
 } else console.log('APT integration requires dpkg and a case-sensitive Linux CI filesystem.');
 metadata['io.test.good'].versions=[];saveMetadata();
 assert.throws(()=>generateDepictions(temporary,temporary,available,[]),/Missing published history/);
} finally {
 // Only remove the exact temporary fixture directory created above.
 assert.equal(path.dirname(temporary),path.resolve(os.tmpdir()));
 assert(path.basename(temporary).startsWith('evolution-policy-'));
 fs.rmSync(temporary,{recursive:true,force:true});
}

