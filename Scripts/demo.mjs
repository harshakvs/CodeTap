import fs from "node:fs";
const read = path => fs.readFileSync(path,"utf8");
const html = read("Demo/page.html")
  .replace("/* PANEL */",()=>read("Chrome/panel.css"))
  .replace("// PANEL",()=>read("Chrome/panel.js"))
  .replace("// GMAIL",()=>read("Chrome/gmail.js").split("function fromMessage")[0])
  .replaceAll("ICON","data:image/png;base64,"+fs.readFileSync("Chrome/icon.png").toString("base64"));
fs.mkdirSync(".build",{recursive:true});
fs.writeFileSync(".build/CodeTap-demo.html",html);
