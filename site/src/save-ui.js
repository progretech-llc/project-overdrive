import * as files from './saves.js';
export async function saveControls(current){
  const root=document.getElementById('slots');
  const note=document.getElementById('saveNote');
  const error=e=>note.textContent=e.message||String(e);
  const refresh=async()=>{
    const rows=await files.list();
    root.replaceChildren();
    for(const entry of rows){
      const {slot,data,backup}=entry;
      const block=document.createElement('article');
      block.className='panel';
      const title=document.createElement('h3');title.textContent='Slot '+slot+(slot===current?' · Active':'');
      const line=document.createElement('p');
      line.textContent=data?data.bot.toUpperCase()+' · '+data.wins+' wins · '+data.crowns+' crowns':'No save yet';
      const link=document.createElement('a');
      link.className='line';link.href='/play/?slot='+slot;
      link.textContent=data?'Resume →':'New run →';
      block.append(title,line,link);
      function action(text,fn,disabled=false){
        const b=document.createElement('button');b.textContent=text;b.disabled=disabled;
        b.onclick=async()=>{try{await fn()}catch(e){error(e)}};block.append(b);
      }
      action('Export',async()=>{
        const url=URL.createObjectURL(await files.exportFile(slot));
        const a=document.createElement('a');a.href=url;a.download='overdrive-'+slot+'.json';a.click();
        setTimeout(()=>URL.revokeObjectURL(url),1500);
      },!data);
      action('Import',()=>{
        const input=document.createElement('input');input.type='file';input.accept='.json,application/json';
        input.onchange=async()=>{
          try{
            if(!input.files.length||data&&!confirm('Install this save in slot '+slot+'? Your previous progress becomes the backup.'))return;
            await files.importFile(slot,input.files[0]);await refresh();note.textContent='Imported slot '+slot+'.';
            if(slot===current)location.href='/play/?slot='+slot;
          }catch(e){error(e)}
        };
        input.click();
      });
      action('Restore backup',async()=>{
        if(!confirm('Restore the last backup to slot '+slot+'?'))return;
        await files.restore(slot);await refresh();note.textContent='Restored slot '+slot+'.';
        if(slot===current)location.href='/play/?slot='+slot;
      },!backup);
      root.append(block);
    }
  };
  await refresh().catch(error);
  return refresh;
}
