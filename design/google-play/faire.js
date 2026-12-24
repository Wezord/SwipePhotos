// Compose les images de la fiche Google Play dans pret/, d'après textes.json.
// node faire.js [dossier des photos d'exemple]
const fs=require('fs'),path=require('path');let pw;try{pw=require('playwright')}catch{pw=require('/opt/node22/lib/node_modules/playwright')}
const ici=__dirname,photos=path.resolve(process.argv[2]||path.join(ici,'../maquette/img')),T=JSON.parse(fs.readFileSync(path.join(ici,'textes.json'),'utf8'));
const u=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`,jpg=n=>u(path.join(photos,n+'.jpg'),'image/jpeg'),png=n=>u(path.join(ici,'ecrans',n+'.png'),'image/png');
const police=`@font-face{font-family:S;font-weight:400 900;src:url(${u(path.join(ici,'police/SchibstedGrotesk.ttf'),'font/ttf')})}*{box-sizing:border-box;margin:0}body{font-family:S;background:#ffcb3d;color:#17181a;overflow:hidden;position:relative}`;
const X='<path d="M14 17C34 38 60 62 87 84M85 13C62 36 38 62 13 88"/>',O='<path d="M66 13C36 3 9 24 9 52 9 78 32 93 55 91 80 88 93 68 90 45 87 24 68 9 42 14"/>';
const mk=(d,c)=>`<svg viewBox="0 0 100 100"><g fill="none" stroke-linecap="round"><g stroke="#fff" stroke-width="11">${d}</g><g stroke="${c}" stroke-width="6.5">${d}</g></g></svg>`;
(async()=>{const b=await pw.chromium.launch(),sortie=path.join(ici,'pret');fs.mkdirSync(sortie,{recursive:true});
const image=async(nom,w,h,corps,css)=>{const p=await b.newPage({viewport:{width:w,height:h}});await p.setContent(`<style>${police}body{width:${w}px;height:${h}px}${css}</style>${corps}`);await p.evaluate(()=>document.fonts.ready);await p.evaluate(()=>Promise.all([...document.images].map(i=>i.decode())));await p.screenshot({path:path.join(sortie,nom)});await p.close()};
// L'icône passe par un canevas : PNG 32 bits, comme demandé.
{const p=await b.newPage(),d=await p.evaluate(async s=>{const i=new Image();i.src=s;await i.decode();const c=Object.assign(document.createElement('canvas'),{width:512,height:512});c.getContext('2d').drawImage(i,0,0);return c.toDataURL('image/png')},u(path.join(ici,'icone.svg'),'image/svg+xml'));fs.writeFileSync(path.join(sortie,'icone-512.png'),Buffer.from(d.split(',')[1],'base64'))}
await image('presentation-1024x500.png',1024,500,`<h1>${T.presentation}</h1>${T.nomSurPresentation?`<p>${T.nom}</p>`:''}<div class="a"><img src="${jpg('f-rue')}">${mk(X,'#dc2a1e')}</div><div class="b"><img src="${jpg('barque')}">${mk(O,'#2354dd')}</div>`,
`h1{position:absolute;left:64px;top:50%;translate:0 -50%;width:400px;font-size:66px;line-height:1.02;letter-spacing:-.03em;font-weight:800}p{position:absolute;left:66px;top:64px;font-size:28px;font-weight:700}
div{position:absolute;background:#fff;padding:10px;box-shadow:0 14px 34px #5a3d0055}div img{display:block;width:100%}div svg{position:absolute;left:50%;top:50%;width:190px;translate:-50% -50%}
.a{width:300px;left:470px;top:34px;rotate:-6deg}.b{width:350px;left:640px;top:196px;rotate:4deg}`);
for(const[i,t]of T.captures.entries())await image(`capture-${i+1}.png`,1080,1920,`<h1>${t}</h1><img src="${png(i+1)}">`,
'h1{height:360px;display:grid;place-items:center;text-align:center;padding:0 90px;font-size:82px;line-height:1.03;letter-spacing:-.025em;font-weight:800;text-wrap:balance}img{position:absolute;left:80px;top:360px;width:920px;height:1560px;border-radius:44px 44px 0 0;box-shadow:0 0 50px #5a3d0040}');
await b.close()})();
