// Compose les images de la fiche Google Play dans pret/, d'après textes.json.
// node faire.js [dossier des photos d'exemple]
const fs=require('fs'),path=require('path');let pw;try{pw=require('playwright')}catch{pw=require('/opt/node22/lib/node_modules/playwright')}
const ici=__dirname,photos=path.resolve(process.argv[2]||path.join(ici,'../maquette/img')),T=JSON.parse(fs.readFileSync(path.join(ici,'textes.json'),'utf8'));
const u=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`,jpg=n=>u(path.join(photos,n+'.jpg'),'image/jpeg'),png=n=>u(path.join(ici,'ecrans',n+'.png'),'image/png');
const police=`@font-face{font-family:S;font-weight:400 900;src:url(${u(path.join(ici,'police/SchibstedGrotesk.ttf'),'font/ttf')})}*{box-sizing:border-box;margin:0}body{font-family:S;background:#dde7ee;color:#17181a;overflow:hidden;position:relative}`;
const poubelle='<svg viewBox="30 41.75 48 48"><path d="M34 46H74A3 3 0 0 1 74 52H34A3 3 0 0 1 34 46ZM36 55H72L69.3 82Q69 85.5 65.5 85.5H42.5Q39 85.5 38.7 82Z" fill="#fff"/><path d="M46 61.5L47 78.5M54 61.5V78.5M62 61.5L61 78.5" fill="none" stroke="#2b2b2c" stroke-width="3" stroke-linecap="round"/></svg>';
const coche='<svg viewBox="0 0 40 40"><circle cx="20" cy="20" r="20" fill="#fff"/><path d="M12 20.3L17.6 25.7L28 14.5" fill="none" stroke="#17181a" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></svg>';
(async()=>{const b=await pw.chromium.launch(),sortie=path.join(ici,'pret');fs.mkdirSync(sortie,{recursive:true});
const image=async(nom,w,h,corps,css)=>{const p=await b.newPage({viewport:{width:w,height:h}});await p.setContent(`<style>${police}body{width:${w}px;height:${h}px}${css}</style>${corps}`);await p.evaluate(()=>document.fonts.ready);await p.evaluate(()=>Promise.all([...document.images].map(i=>i.decode())));await p.screenshot({path:path.join(sortie,nom)});await p.close()};
// L'icône passe par un canevas : PNG 32 bits, comme demandé.
{const p=await b.newPage(),d=await p.evaluate(async s=>{const i=new Image();i.src=s;await i.decode();const c=Object.assign(document.createElement('canvas'),{width:512,height:512});c.getContext('2d').drawImage(i,0,0);return c.toDataURL('image/png')},u(path.join(ici,'icone.svg'),'image/svg+xml'));fs.writeFileSync(path.join(sortie,'icone-512.png'),Buffer.from(d.split(',')[1],'base64'))}
await image('presentation-1024x500.png',1024,500,`<h1>${T.presentation}</h1>${T.nomSurPresentation?`<p>${T.nom}</p>`:''}<div class="a"><img src="${jpg('f-rue')}"><i></i>${poubelle}</div><div class="b"><img src="${jpg('barque')}">${coche}</div>`,
`h1{position:absolute;left:64px;top:50%;translate:0 -50%;width:400px;font-size:66px;line-height:1.02;letter-spacing:-.03em;font-weight:800}p{position:absolute;left:66px;top:64px;font-size:28px;font-weight:700}
div{position:absolute;box-shadow:0 14px 34px #00000038}div img{display:block;width:100%}div svg{position:absolute;left:50%;top:50%;width:120px;translate:-50% -50%}
i{position:absolute;inset:0;background:#101113b8}.a{width:300px;left:470px;top:34px;rotate:-6deg}.b{width:350px;left:640px;top:196px;rotate:4deg}`);
for(const[i,t]of T.captures.entries())await image(`capture-${i+1}.png`,1080,1920,`<h1>${t}</h1><img src="${png(i+1)}">`,
'h1{height:360px;display:grid;place-items:center;text-align:center;padding:0 90px;font-size:82px;line-height:1.03;letter-spacing:-.025em;font-weight:800;text-wrap:balance}img{position:absolute;left:80px;top:360px;width:920px;height:1560px;border-radius:44px 44px 0 0;box-shadow:0 0 50px #0000001f}');
await b.close()})();
