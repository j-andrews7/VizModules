# Rscript extract_controls.R <app dir> <VizModules library> <port> <out.json>: the controls of a finished VizModules app
source("common.R"); a <- commandArgs(TRUE)
x <- start_app(a[1], as.integer(a[3]), c(R_LIBS = a[2])); ev <- x$ev; wait_plots(ev); Sys.sleep(3); open_tabs(ev)
js <- r"---((function(){
 var V=Shiny.shinyapp.$inputValues, typ={}; Object.keys(V).forEach(k=>{typ[k.split(':')[0]]=[k,V[k]]});
 var tips={}; document.querySelectorAll('script').forEach(s=>{var m=s.textContent.match(/addTooltip\('([^']+)'[\s\S]*?'title': '([\s\S]*)'\}\)\}, 500/); if(m) tips[m[1]]=m[2].replace(/\\'/g,"'")});
 var out=[]; document.querySelectorAll('.shiny-bound-input').forEach(function(e){
  if(!/^(box|line)-/.test(e.id)||/TabsetPanel$/.test(e.id)) return;
  var c=e.closest('.vizmodules-input-cell')||e.closest('.shiny-input-container')||e, pane=e.closest('.tab-pane'), tab=pane?pane.getAttribute('data-value'):'';
  var h=0,y=e; while(y&&!y.classList.contains('tab-pane')){ if(getComputedStyle(y).display=='none'&&y!==e) h=1; y=y.parentElement }
  var ch=e.virtualSelect?e.virtualSelect.options.map(o=>o.value):e.tagName=='SELECT'?[...e.options].map(o=>o.value):null;
  var tip=''; [c,...c.querySelectorAll('[id]')].concat(e.parentElement).forEach(z=>{if(!tip&&tips[z.id]) tip=tips[z.id]});
  out.push({id:e.id,tab:tab,label:((c.querySelector('label')||{}).textContent||e.textContent||'').trim(),kind:e.virtualSelect?'select':e.classList.contains('shiny-colour-input')?'color':e.classList.contains('jqui-orderInput')?'order':e.classList.contains('multi-color-picker')?'palette':e.tagName=='BUTTON'?'button':e.type,
   key:(typ[e.id]||[])[0],value:(typ[e.id]||[])[1],hidden:h,multiple:!!(e.virtualSelect&&e.virtualSelect.multiple),choices:ch,min:e.min||null,max:e.max||null,step:e.step||null,tip:tip});
 }); return JSON.stringify(out)})())---"
writeLines(ev(js), a[4], useBytes = TRUE); invisible(x$b$close()); invisible(x$bg$kill())
