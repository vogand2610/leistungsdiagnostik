import '@fontsource/barlow/latin-400.css';
import '@fontsource/barlow/latin-500.css';
import '@fontsource/barlow/latin-600.css';
import '@fontsource/barlow-condensed/latin-500.css';
import '@fontsource/barlow-condensed/latin-600.css';
import '@fontsource/barlow-condensed/latin-700.css';
import '@fontsource/barlow-condensed/latin-800.css';
import './styles.css';
import {registerSW} from 'virtual:pwa-register';
import './app.js';

/* Updates: Beim Start wird eine neue Version sofort aktiviert (noch nichts eingegeben).
   Kommt sie waehrend der Nutzung, erscheint eine Leiste zum Aktualisieren, damit keine Eingabe verloren geht.
   Nach Updates wird alle 30 Minuten und beim Zurueckkehren ins Fenster gesucht. */
const t0=Date.now();
/* neue Version aktivieren; falls die Seite (noch) nicht vom Service Worker gesteuert wird, kommt kein Signal: dann selbst neu laden */
const applyUpdate=()=>{updateSW(true);setTimeout(()=>location.reload(),3000);};
const updateSW=registerSW({immediate:true,
  onNeedRefresh(){if(Date.now()-t0<8000)applyUpdate();else showUpdate();},
  onRegisteredSW(url,r){if(!r)return;
    const check=()=>{if(navigator.onLine&&!r.installing)r.update().catch(()=>{});};
    setInterval(check,30*60*1000);
    document.addEventListener('visibilitychange',()=>{if(document.visibilityState==='visible')check();});}
});
function showUpdate(){
  if(document.getElementById('updBar'))return;
  const d=document.createElement('div');d.id='updBar';d.className='updbar no-print';d.setAttribute('role','status');
  d.innerHTML='<span>Neue Version verfügbar.</span><button class="btn primary small" type="button">Jetzt aktualisieren</button><button class="btn ghost small" type="button">Später</button>';
  const [go,later]=d.querySelectorAll('button');
  go.addEventListener('click',()=>{go.disabled=true;go.textContent='Wird aktualisiert …';applyUpdate();});
  later.addEventListener('click',()=>d.remove());
  document.body.appendChild(d);
}
