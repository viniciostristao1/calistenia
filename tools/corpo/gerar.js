// Converte os traços do corpo (SVG, corpo_dados.js) no arquivo Dart que o app desenha.
// Uso: node tools/corpo/gerar.js   (grava app/lib/features/movimento/corpo_dados.dart)
// Saída: só comandos absolutos (M L Q C Z) com números inteiros em décimos, separados por espaço.
const fs=require('fs'),path=require('path');
const CORPO=new Function(fs.readFileSync(path.join(__dirname,'corpo_dados.js'),'utf8')+';return CORPO')();
const n=v=>String(Math.round(v*10));
function arco(x1,y1,rx,ry,phi,fa,fs_,x2,y2){ // arco SVG -> curvas cúbicas
  if(!rx||!ry)return[['L',x2,y2]];
  const s=Math.sin(phi*Math.PI/180),c=Math.cos(phi*Math.PI/180),dx=(x1-x2)/2,dy=(y1-y2)/2,xp=c*dx+s*dy,yp=-s*dx+c*dy;
  rx=Math.abs(rx);ry=Math.abs(ry);const l=xp*xp/(rx*rx)+yp*yp/(ry*ry);if(l>1){rx*=Math.sqrt(l);ry*=Math.sqrt(l)}
  const k=(fa===fs_?-1:1)*Math.sqrt(Math.max(0,(rx*rx*ry*ry-rx*rx*yp*yp-ry*ry*xp*xp)/(rx*rx*yp*yp+ry*ry*xp*xp)));
  const cxp=k*rx*yp/ry,cyp=-k*ry*xp/rx,cx=c*cxp-s*cyp+(x1+x2)/2,cy=s*cxp+c*cyp+(y1+y2)/2;
  const a1=Math.atan2((yp-cyp)/ry,(xp-cxp)/rx);let d=Math.atan2((-yp-cyp)/ry,(-xp-cxp)/rx)-a1;
  if(!fs_&&d>0)d-=2*Math.PI;if(fs_&&d<0)d+=2*Math.PI;
  const m=Math.max(1,Math.ceil(Math.abs(d)/(Math.PI/2)-1e-9)),q=d/m,t=4/3*Math.tan(q/4),o=[];
  for(let i=0;i<m;i++){const a=a1+i*q,b=a+q,P=(u,v)=>[cx+c*rx*u-s*ry*v,cy+s*rx*u+c*ry*v];
    const A=P(Math.cos(a)-t*Math.sin(a),Math.sin(a)+t*Math.cos(a)),B=P(Math.cos(b)+t*Math.sin(b),Math.sin(b)-t*Math.cos(b)),E=P(Math.cos(b),Math.sin(b));o.push(['C',...A,...B,...E])}
  return o}
function absoluto(d,dx){
  const tk=d.match(/[a-zA-Z]|-?(?:\d+\.\d*|\.\d+|\d+)(?:e-?\d+)?/g);let i=0,x=0,y=0,sx=0,sy=0,cmd='',o=[];
  const num=()=>parseFloat(tk[i++]);
  // bandeiras do arco podem vir coladas no número seguinte ("01.5"): separa.
  const band=()=>{const t=tk[i];if(t==='0'||t==='1'){i++;return +t}tk[i]=t.slice(1);return +t[0]};
  const sai=(c,...p)=>o.push(c+(p.length?' ':'')+p.map((v,k)=>n(k%2?v:v+dx)).join(' '));
  while(i<tk.length){if(/[a-zA-Z]/.test(tk[i]))cmd=tk[i++];const r=cmd===cmd.toLowerCase();const X=()=>num()+(r?x:0),Y=()=>num()+(r?y:0);
    switch(cmd.toUpperCase()){
      case'M':{const a=X(),b=Y();x=sx=a;y=sy=b;sai('M',x,y);cmd=r?'l':'L';break}
      case'L':{const a=X(),b=Y();x=a;y=b;sai('L',x,y);break}
      case'C':{const p=[X(),Y(),X(),Y(),X(),Y()];sai('C',...p);x=p[4];y=p[5];break}
      case'Q':{const p=[X(),Y(),X(),Y()];sai('Q',...p);x=p[2];y=p[3];break}
      case'A':{const rx=num(),ry=num(),ph=num(),fa=band(),f2=band(),a=X(),b=Y();for(const[c,...p]of arco(x,y,rx,ry,ph,fa,f2,a,b))sai(c,...p);x=a;y=b;break}
      case'Z':o.push('Z');x=sx;y=sy;break;
      default:throw new Error('comando '+cmd)}}
  return o.join(' ')}
const linhas=l=>Object.entries(CORPO[l]).map(([k,v])=>`  '${k}':\n      '${v.map(p=>absoluto(p,l==='b'?-724:0)).join(' ')}',`).join('\n');
fs.writeFileSync(path.join(__dirname,'../../app/lib/features/movimento/corpo_dados.dart'),
`// GERADO por tools/corpo/gerar.js: não editar à mão.
// Traços do corpo: react-native-body-highlighter 3.2.0, licença MIT,
// Copyright (c) 2022 ELABBASSI Hicham (texto em assets/licencas/corpo.txt).
// Comandos absolutos M L Q C Z, números em décimos, numa tela de 724 x 1448.

const corpoFrente = <String, String>{
${linhas('f')}
};

const corpoCostas = <String, String>{
${linhas('b')}
};
`);
