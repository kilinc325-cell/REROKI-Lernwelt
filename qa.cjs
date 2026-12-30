const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(process.argv[2]||'RERO-4.1/index.html','utf8');const js=html.split('<script>')[1].split('</script>')[0];const stub={style:{},classList:{toggle(){}},setAttribute(){},addEventListener(){}};let store={};const ctx=vm.createContext({document:{getElementById:()=>stub,addEventListener(){},documentElement:{}},localStorage:{getItem:k=>store[k],setItem:(k,v)=>store[k]=v},window:{scrollTo(){}},navigator:{},console,setTimeout,clearTimeout});vm.runInContext(js.replace(/home\(\);if\('serviceWorker'[^\n]+/,'')+`\nglobalThis.out={DICT,V,LANG,BOOKS,VOCAB,SUBJECTS,gradeSubjects,buildPool,assembleRound,promptKey,setLang:l=>lang=l};`,ctx);
const {DICT,V,LANG,BOOKS,VOCAB,SUBJECTS,gradeSubjects,buildPool,assembleRound,promptKey,setLang}=ctx.out;
for(let [k,v] of Object.entries(DICT))for(let i=0;i<LANG.length;i++)assert(v[i]&&typeof v[i]==='string',`Missing UI translation ${k} ${LANG[i]}`);
const exact=new Map(SUBJECTS.map(s=>[s,new Set()]));let configs=0,questions=0,rounds=0,numericChecks=0,minPool=Infinity,maxPool=0;let breakdown={};
// independent answer checks for all generated numeric exercises using the displayed expression
function expected(q,s,g){let x=q.q,r;
 if(q.clock)return q.clock[0]+':'+String(q.clock[1]).padStart(2,'0');
 if((r=x.match(/^(\d+) \+ (\d+) = \?$/)))return +r[1]+ +r[2];
 if((r=x.match(/^(\d+) − (\d+) = \?$/)))return r[1]-r[2];
 if((r=x.match(/^−(\d+) \+ (\d+) = \?$/)))return -r[1]+ +r[2];
 if((r=x.match(/^(\d+) × (\d+) = \?$/)))return r[1]*r[2];
 if((r=x.match(/^(\d+) ÷ (\d+) = \?$/)))return r[1]/r[2];
 if((r=x.match(/^(\d+) × \? = (\d+)$/)))return r[2]/r[1];
 if((r=x.match(/^(\d+)  \?  (\d+)$/)))return +r[1]===+r[2]?'=':+r[1]>+r[2]?'>':'<';
 if((r=x.match(/^(\d+)\/(\d+) \+ (\d+)\/\2 = \?\/\2$/)))return +r[1]+ +r[3];
 if((r=x.match(/^(\d+)% × (\d+) = \?$/)))return r[1]*r[2]/100;
 if((r=x.match(/^(\d+)x ([+−]) (\d+) = (-?\d+)\nx = \?$/)))return (r[4]-(r[2]==='+'?1:-1)*r[3])/r[1];
 if((r=x.match(/^f\(x\) = (\d+)x² \+ (\d+)\nf\((\d+)\) = \?$/)))return r[1]*r[3]**2+ +r[2];
 if((r=x.match(/^a = (\d+); b = (\d+)\nc = √\(a² \+ b²\) = \?$/)))return Math.sqrt(r[1]**2+r[2]**2);
 if((r=x.match(/^f\(x\) = (\d+)x² \+ (\d+)x\nf′\((\d+)\) = \?$/)))return 2*r[1]*r[3]+ +r[2];
 if((r=x.match(/^f\(x\) = (\d+)x³\nf′\((\d+)\) = \?$/)))return 3*r[1]*r[2]**2;
 if((r=x.match(/^∫₀² (\d+)x \+ (\d+) dx = \?$/)))return 2*r[1]+2*r[2];
 if((r=x.match(/^2ˣ = (\d+)\nx = \?$/)))return Math.log2(r[1]);
 if((r=x.match(/^m = (\d+) kg; a = (\d+) m\/s²\nF = m·a = \? N$/)))return r[1]*r[2];
 if((r=x.match(/^s = (\d+) m; t = (\d+) s\nv = s\/t = \? m\/s$/)))return r[1]/r[2];
 if((r=x.match(/^U = (\d+) V; R = (\d+) Ω\nI = U\/R = \? A$/)))return r[1]/r[2];
 if((r=x.match(/^U = (\d+) V; I = (\d+) A\nP = U·I = \? W$/)))return r[1]*r[2];
 if((r=x.match(/\n([01]+)₂ = \?$/)))return parseInt(r[1],2);
 if((r=x.match(/^(\d+)₁₀ → \?₂$/)))return (+r[1]).toString(2);
 if((r=x.match(/^(\d+) mod (\d+) = \?$/)))return r[1]%r[2];
 if(s==='logic'&&g>0){const nums=x.split('\n')[1].match(/\d+/g).map(Number);return g>=8?3*nums[4]-3*nums[3]+nums[2]:2*nums[4]-nums[3]}
 if(s==='math'&&g===0)return x.split('\n')[0].trim().split(/\s+/).length;
 return undefined;
}
function validateRound(round){assert.equal(round.length,10);let seen=new Set(),counts={};for(let {question:q} of round){assert(!seen.has(promptKey(q)),`Repeated ${q.q}`);seen.add(promptKey(q));assert.equal(new Set(q.options).size,q.options.length);assert.equal(q.options.filter(x=>x===q.answer).length,1);let n=q.options.length;assert(n===3||n===4);counts[n]??=Array(n).fill(0);counts[n][q.options.indexOf(q.answer)]++}for(let a of Object.values(counts))assert(Math.max(...a)-Math.min(...a)<=1,`Unbalanced ${a}`);rounds++}
for(let lang of LANG){setLang(lang);for(let g=0;g<=13;g++)for(let l=1;l<=3;l++){let subjects=gradeSubjects({grade:g});for(let s of subjects){let pool=buildPool(s,g,l);configs++;questions+=pool.length;minPool=Math.min(minPool,pool.length);maxPool=Math.max(maxPool,pool.length);assert(pool.length>=10);let seen=new Set();for(let q of pool){assert(!seen.has(promptKey(q)));seen.add(promptKey(q));assert(q.alternatives.length>=2);assert(!q.alternatives.includes(q.answer));assert.equal(new Set(q.alternatives).size,q.alternatives.length);let ans=expected(q,s,g);if(ans!==undefined){assert.equal(q.answer,String(ans),`${lang} ${g} ${s} ${q.q}`);numericChecks++}else if(['math','mental','cs','logic','clock'].includes(s)&&!(s==='logic'&&g===0))throw Error('Missing numeric test for '+q.q);if(lang==='de')exact.get(s).add(promptKey(q)+'|'+q.answer)}validateRound(assembleRound(Array(10).fill(s),g,l));if(lang==='de')for(let i=0;i<4;i++)validateRound(assembleRound(Array(10).fill(s),g,l))}validateRound(assembleRound(Array.from({length:10},(_,i)=>subjects[i%subjects.length]),g,l))}}
for(let [s,set] of exact)breakdown[s]=set.size;let all=new Set([...exact.values()].flatMap(x=>[...x]));let report={version:'4.1',locales:LANG.length,interfaceKeys:Object.keys(DICT).length,missingInterfaceValues:0,subjectCount:SUBJECTS.length,gradeCount:14,levels:3,configs,questionEntriesScanned:questions,uniqueGermanQuestionsAcrossGradesLevelsAndSubjects:all.size,germanQuestionsBySubject:breakdown,minPool,maxPool,rounds,numericChecks,books:BOOKS.length,bookLocales:BOOKS[0].length,vocabularyRows:VOCAB.length,scope:'Generated pools available in gradeSubjects; different translations, grades and difficulty settings do not inflate unique German count. Numeric checks independently evaluate displayed equations; factual/language items structurally checked, not independently curriculum-certified.'};fs.writeFileSync('qa-result.json',JSON.stringify(report,null,2));console.log(JSON.stringify(report,null,2));
