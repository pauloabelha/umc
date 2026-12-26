import {chromium} from 'playwright';
import {pathToFileURL} from 'node:url';
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox']});
try {
 const p=await browser.newPage();
 await p.goto(pathToFileURL(process.cwd()+'/booklet-print.html').href);
 await p.evaluate(()=>document.fonts.ready);
 await p.pdf({path:'UMC-Booklet.pdf',format:'A4',preferCSSPageSize:true,printBackground:true,displayHeaderFooter:true,headerTemplate:'<span></span>',footerTemplate:'<div style="font-size:9px;color:#678176;width:100%;margin:0 18mm;text-align:right">UMC · <span class="pageNumber"></span> / <span class="totalPages"></span></div>',margin:{bottom:'17mm'}});
} finally {await browser.close();}
