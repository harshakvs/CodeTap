import fs from "node:fs";
import vm from "node:vm";
import { createHash } from "node:crypto";
import assert from "node:assert/strict";
import { test } from "node:test";

const read = path => fs.readFileSync(new URL("../" + path, import.meta.url), "utf8");
test("extension ID, allowed origin and permissions match the native host", () => {
  const manifest = JSON.parse(read("Chrome/manifest.json"));
  const id = createHash("sha256").update(Buffer.from(manifest.key, "base64")).digest("hex")
    .slice(0, 32).replace(/./g, n => String.fromCharCode(97 + parseInt(n, 16)));
  for (const path of ["Sources/Browser.swift", "Scripts/connect-chrome.sh"]) {
    assert(read(path).includes("chrome-extension://" + id + "/"));
  }
  assert.deepEqual(manifest.permissions, ["activeTab","scripting","storage","nativeMessaging"]);
  assert(!manifest.host_permissions && !manifest.content_scripts && !manifest.oauth2);
  assert.equal(manifest.action.default_popup,"popup.html");
});

function worker(options={}) {
  const tab = {id:1, windowId:2, url:options.url ?? "https://login.example.com/verify", active:true};
  const scripts = [], messages = [], prompts = [];
  const chrome = {
    action:{setTitle:async()=>{}, setBadgeText:async()=>{}, openPopup:async opts=>prompts.push(opts.windowId)},
    scripting:{async executeScript(input) {
      scripts.push(input);
      return [{result:options.valid??true,documentId:"first"}];
    }},
    storage:{local:{get:async key=>({[key]:options.allowed??true})}},
    windows:{get:async()=>({focused:true})},
    tabs:{get:async()=>scripts.length ? {...tab,...options.next}:tab},
    runtime:{onMessage:{addListener(){}},async sendNativeMessage(name,message) {
      assert.equal(name,"io.github.harshakvs.codetap");
      messages.push({...message});
      return options.cancel ? {} : {code:"012345"};
    }}
  };
  const ctx=vm.createContext({chrome,URL,importScripts(){},crypto:{randomUUID:()=>"test-id"}});
  for (const name of ["field","target","worker"]) vm.runInContext(read("Chrome/"+name+".js"),ctx);
  return {ctx,tab,scripts,messages,prompts};
}

test("only hostname leaves Chrome and only the first document receives the reply",async()=>{
  const {ctx,scripts,messages}=worker();
  await ctx.macPicker(1);
  assert.deepEqual(messages,[{host:"login.example.com"}]);
  assert.equal(scripts.length,2);
  assert.equal(scripts[1].target.documentIds[0],"first");
  assert.equal(scripts[1].args[2],"012345");
});
test("abort on tab change, navigation, dismissal or invalid field",async()=>{
  for(const options of [{next:{active:false}},{next:{windowId:7}},
    {next:{url:"https://login.example.com/other"}},{cancel:true},{valid:false}]){
    const {ctx,scripts,messages}=worker(options);
    await ctx.macPicker(1);
    assert.equal(scripts.length,1);
    if(options.valid===false)assert.equal(messages.length,0);
  }
});
test("no request from nonstandard origins",async()=>{
  for(const url of ["http://example.org","chrome://settings","https://user@example.org",
    "file:///demo","https://example.org:8443","https://localhost/"]){
    const {ctx,scripts,messages}=worker({url});
    await ctx.macPicker(1);
    assert.equal(scripts.length+messages.length,0);
  }
});
test("only the active top frame on an opted-in site can suggest opening",async()=>{
  for(const allowed of [true,false]) {
    const {ctx,tab,prompts}=worker({allowed});
    for (const frameId of [1,0]) await ctx.openForSite({tab,url:tab.url,frameId});
    await ctx.openForSite({tab,url:"https://elsewhere.example",frameId:0});
    await ctx.openForSite({tab:{...tab,active:false},url:tab.url,frameId:0});
    assert.deepEqual(prompts,allowed?[2]:[]);
  }
});

const addr = "security@roho.example";
function message(snippet="Your sign-in code is 012345.",age=2000,from=addr) {
  return {internalDate:String(Date.now()-age),snippet,payload:{headers:[
    {name:"From",value:"Roho <"+from+">"},{name:"Subject",value:"Verify your sign-in"},
    {name:"Authentication-Results",value:"mx.google.com; dkim=pass; dmarc=pass (p=REJECT) header.from=roho.example"}
  ]}};
}
function gmail(fetch=()=>{throw Error("Unexpected network request")}) {
  return vm.runInNewContext(read("Chrome/gmail.js")+";({fromMessage,latest,codeFromText})",{URL,URLSearchParams,fetch});
}
test("one recent numeric code, repeated in subject and preview",()=>{
  const {fromMessage,codeFromText}=gmail();
  const m=message();
  m.payload.headers[1].value="012345 is your login code";
  assert.equal(fromMessage(m,addr).code,"012345");
  assert.equal(codeFromText("Your OTP is 012 345."),"012345");
  assert.equal(codeFromText("Please call 123456."),null);
  assert.equal(codeFromText("AB743"),"AB743");
});
test("reject wrong senders, missing alignment, stale dates, competing candidates and malformed data",()=>{
  const {fromMessage}=gmail();
  const spoof=message();
  spoof.payload.headers[2].value="notgoogle.example; dmarc=pass header.from=roho.example";
  const failed=message();
  failed.payload.headers[2].value="mx.google.com; dmarc=fail header.from=roho.example";
  const wrong=message();
  wrong.payload.headers[2].value="mx.google.com; dmarc=pass header.from=evil.example";
  const two=message();
  two.payload.headers.push({name:"From",value:addr});
  for(const candidate of [spoof,failed,wrong,two,message(undefined,1,"other@roho.example"),
    message("OTP: 012345 or 999999"),message(undefined,121000),message(undefined,-10000),
    message("A receipt for 120000"),message("OTP: 123456789"),{},null]) {
    assert.equal(fromMessage(candidate,addr),null);
  }
});
test("Gmail requests use one explicit sender, max one matching inbox preview and no redirects",async()=>{
  let calls=0;
  const {latest}=gmail(async(url,options)=>{
    calls++;
    assert.equal(url.origin,"https://gmail.googleapis.com");
    assert.equal(options.redirect,"error");
    assert.equal(options.cache,"no-store");
    assert.equal(options.credentials,"omit");
    assert.equal(options.headers.Authorization,"Bearer fixture");
    const p=url.searchParams;
    if(calls===1){
      assert.equal(p.get("labelIds"),"INBOX");assert.equal(p.get("maxResults"),"1");
      assert.match(p.get("q"),/^from:security@roho\.example after:\d+$/);
      return {ok:true,json:async()=>({messages:[{id:"demo"}]})};
    }
    assert.equal(p.get("fields"),"internalDate,snippet,payload(headers)");
    return {ok:true,json:async()=>message()};
  });
  assert.equal((await latest(addr,"fixture")).code,"012345");
  assert.equal(calls,2);
  await assert.rejects(latest(addr+" OR from:other@roho.example","fixture"));
  assert.equal(calls,2);
});
test("provider errors and empty results cannot invent a code",async()=>{
  assert.equal(await gmail(async()=>({ok:true,json:async()=>({})})).latest(addr,"fixture"),null);
  await assert.rejects(gmail(async()=>({ok:false,status:403})).latest(addr,"fixture"));
});
